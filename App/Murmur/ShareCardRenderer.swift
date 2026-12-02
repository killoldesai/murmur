import SwiftUI
import UIKit
import MurmurCore
import MurmurUI

/// Turns a transcript line into a PNG file the share sheet can send.
@MainActor
enum ShareCardRenderer {
    /// Returns the picture's file URL (in the temporary folder), or `nil` if it could not be drawn.
    static func makePNG(quote: String, byline: String, title: String) -> URL? {
        let card = ShareCardView(quote: quote, byline: byline, title: title)
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: card)
        // One point is one pixel, so the file is exactly 1080 x 1350.
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(
            width: MurmurTheme.ShareCard.width,
            height: MurmurTheme.ShareCard.height
        )
        guard let data = renderer.uiImage?.pngData() else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(ShareCardText.fileName(forTitle: title))
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
