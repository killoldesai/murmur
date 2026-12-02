import Foundation

/// Turns spoken punctuation into the real thing: "hello comma how are you question mark" becomes
/// "Hello, how are you?". Also "new line", "new paragraph", "open quote" and "close quote".
/// English only, and off by default, because people say "period" and "comma" in normal speech too.
public enum SpokenCommands {
    public static let hint = "Say “comma”, “period”, “question mark”, “new line” or “new paragraph” and Murmur types the symbol or break instead. English only. Turn it off if you often say these words in normal speech."

    /// The commands are English words, so other languages are left alone.
    public static func supports(language: String?) -> Bool {
        guard let language else { return true }
        let code = language.lowercased()
        return code == "en" || code.hasPrefix("en-") || code.hasPrefix("en_")
    }

    // MARK: - One piece of text

    /// Applies the commands to text. Text without any command is returned exactly as it was.
    /// A paragraph command leaves "\n\n" and a line command "\n", also at the start or end.
    public static func apply(to text: String) -> String {
        var current = text
        var changed = false
        let passes: [(NSRegularExpression, (String, Bool) -> (String, Bool))] = [
            (newlines, { command, _ in (command.contains("paragraph") ? "\n\n" : "\n", true) }),
            (opening, { command, atStart in
                let mark = (command.contains("paren") || command.contains("bracket")) ? "(" : "“"
                return ((atStart ? "" : " ") + mark, false)
            }),
            (closing, { command, _ in ((command.contains("paren") || command.contains("bracket")) ? ")" : "”", false) }),
            (punctuation, { command, _ in
                let symbol = symbols[command.replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "  ", with: " ")] ?? ","
                return (symbol, ".?!".contains(symbol))
            }),
        ]
        for (regex, transform) in passes {
            let result = replace(regex, in: current, transform)
            if result.matched {
                current = result.text
                changed = true
            }
        }
        return changed ? tidy(current) : text
    }

    // MARK: - A whole transcript

    /// Applies the commands to every segment. Whisper splits speech at pauses, so a command often
    /// lands at the start of the next segment ("…how are you" | "question mark Next topic"): the
    /// symbol moves to the end of the previous segment. A segment left empty is dropped.
    /// A paragraph break between segments is a trailing "\n" on the earlier one (segments are
    /// joined with "\n" for copy and export, so that gives a blank line).
    public static func apply(to segments: [TranscriptSegment]) -> [TranscriptSegment] {
        var output: [TranscriptSegment] = []
        var paragraphAfter: [Bool] = []
        func markParagraph() {
            if !paragraphAfter.isEmpty { paragraphAfter[paragraphAfter.count - 1] = true }
        }

        for segment in segments {
            let processed = apply(to: segment.text)
            guard processed != segment.text else {
                output.append(segment)
                paragraphAfter.append(false)
                continue
            }
            var text = processed
            let leading = text.prefix(while: { $0 == "\n" }).count
            text = String(text.dropFirst(leading))
            let trailing = text.reversed().prefix(while: { $0 == "\n" }).count
            text = String(text.dropLast(trailing)).trimmingCharacters(in: .whitespaces)
            if leading >= 2 { markParagraph() }

            // Punctuation spoken first belongs to the end of the previous segment.
            let moved = text.prefix(while: { ",.;:!?".contains($0) })
            if let symbol = moved.first, !output.isEmpty {
                text = String(text.dropFirst(moved.count)).trimmingCharacters(in: .whitespaces)
                let previous = output[output.count - 1].text
                if let last = previous.last, !",.;:!?".contains(last) {
                    output[output.count - 1].text = previous + String(symbol)
                }
                if ".?!".contains(symbol) { text = capitalizingFirstLetter(text).text }
            }

            if text.isEmpty {
                if trailing >= 2 { markParagraph() }
                continue
            }
            var kept = segment
            kept.text = text
            output.append(kept)
            paragraphAfter.append(trailing >= 2)
        }
        for index in output.indices where paragraphAfter[index] {
            output[index].text += "\n"
        }
        return output
    }

    // MARK: - Internals

    private static let symbols: [String: String] = [
        "comma": ",",
        "period": ".",
        "full stop": ".",
        "question mark": "?",
        "exclamation mark": "!",
        "exclamation point": "!",
        "colon": ":",
        "semicolon": ";",
        "semi colon": ";",
    ]

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // The patterns are fixed in this file, so they always compile.
        // swiftlint:disable:next force_try
        try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
    }

    /// "new paragraph". Eats the commas and spaces before it and the punctuation Whisper puts after
    /// it, but not a full stop before it: that one ends the previous sentence.
    private static let newlines = regex(#"[ \t,]*\b(new paragraph|next paragraph|new line|newline|next line)\b[ \t.,;:!?]*"#)
    private static let opening = regex(#"[ \t]*\b(open quotes?|begin quotes?|start quotes?|open parenthesis|open paren|open bracket)\b[ \t.,;:!?]*"#)
    private static let closing = regex(#"[ \t,]*\b(close quotes?|end quotes?|unquote|close parenthesis|close paren|close bracket)\b"#)
    /// "comma". Eats the punctuation Whisper may have put around the word ("Hello, comma, how").
    private static let punctuation = regex(#"[ \t]*[,.;:!?]?[ \t]*\b(comma|period|full stop|question mark|exclamation mark|exclamation point|semi[- ]?colon|colon)\b[,.;:!?]*"#)

    /// Replaces every match left to right. `transform` gets the command and whether it is at the
    /// very start, and returns the replacement and whether the next letter should be a capital.
    private static func replace(
        _ regex: NSRegularExpression,
        in text: String,
        _ transform: (String, Bool) -> (String, Bool)
    ) -> (text: String, matched: Bool) {
        let ns = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        guard !matches.isEmpty else { return (text, false) }

        var output = ""
        var cursor = 0
        var capitalize = false
        for match in matches {
            let literal = ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            if capitalize {
                let result = capitalizingFirstLetter(literal)
                output += result.text
                capitalize = !result.consumed
            } else {
                output += literal
            }
            let command = ns.substring(with: match.range(at: 1)).lowercased()
            let replacement = transform(command, match.range.location == 0)
            output += replacement.0
            capitalize = replacement.1
            cursor = match.range.location + match.range.length
        }
        let tail = ns.substring(from: cursor)
        output += capitalize ? capitalizingFirstLetter(tail).text : tail
        return (output, true)
    }

    /// Upper-cases the first letter. `consumed` is false when there was only white space, so the
    /// capital still waits for the next piece of text.
    private static func capitalizingFirstLetter(_ text: String) -> (text: String, consumed: Bool) {
        guard let index = text.firstIndex(where: { !$0.isWhitespace }) else { return (text, false) }
        var result = text
        let character = result[index]
        if character.isLetter {
            result.replaceSubrange(index...index, with: String(character).uppercased())
        }
        return (result, true)
    }

    /// Tidies spacing and doubled punctuation left behind by the replacements.
    private static func tidy(_ text: String) -> String {
        var result = text
        let steps: [(String, String)] = [
            (#"[ \t]{2,}"#, " "),
            (#"[ \t]+([,.;:!?”)])"#, "$1"),
            (#"([“(])[ \t]+"#, "$1"),
            (#"[ \t]*\n[ \t]*"#, "\n"),
            (#"([?!])[.,;:]+"#, "$1"),
            (#"\.,"#, "."),
            (#",{2,}"#, ","),
        ]
        for (pattern, template) in steps {
            result = result.replacingOccurrences(of: pattern, with: template, options: .regularExpression)
        }
        return result.trimmingCharacters(in: .whitespaces)
    }
}
