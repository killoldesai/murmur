import SwiftUI
import MurmurCore

/// The picture people post: one quote from a transcript, who said it, and the Murmur name.
/// Flat and solid like the rest of the app (no gradients). Fixed size, drawn the same everywhere,
/// and turned into an image by the app (`ImageRenderer`).
public struct ShareCardView: View {
    public let quote: String
    public let byline: String
    public let title: String

    public init(quote: String, byline: String, title: String) {
        self.quote = quote
        self.byline = byline
        self.title = title
    }

    private typealias Card = MurmurTheme.ShareCard

    private var quoteFont: Font {
        switch ShareCardText.sizeClass(for: quote) {
        case .large: Card.quoteLarge
        case .medium: Card.quoteMedium
        case .small: Card.quoteSmall
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 24) {
                WaveMark()
                    .frame(width: Card.markSize, height: Card.markSize)
                Text("Murmur")
                    .font(Card.brand)
                    .foregroundStyle(MurmurTheme.Colors.textPrimary)
            }

            Spacer(minLength: 40)

            HStack(alignment: .top, spacing: 44) {
                Capsule()
                    .fill(MurmurTheme.Colors.accent)
                    .frame(width: Card.barWidth)
                VStack(alignment: .leading, spacing: 44) {
                    Text(quote)
                        .font(quoteFont)
                        .foregroundStyle(MurmurTheme.Colors.textPrimary)
                        .lineSpacing(10)
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(byline)
                            .font(Card.byline)
                            .foregroundStyle(MurmurTheme.Colors.accent)
                        Text(title)
                            .font(Card.detail)
                            .foregroundStyle(MurmurTheme.Colors.textSecondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer(minLength: 40)

            Text("Transcribed privately, on my device")
                .font(Card.detail)
                .foregroundStyle(MurmurTheme.Colors.textTertiary)
        }
        .padding(Card.padding)
        .frame(width: Card.width, height: Card.height, alignment: .topLeading)
        .background(MurmurTheme.Colors.background)
    }
}

/// The five-bar waveform from the app icon, without its tile.
private struct WaveMark: View {
    private let heights: [CGFloat] = [0.46, 0.27, 0.10, 0.27, 0.46]

    var body: some View {
        GeometryReader { proxy in
            let side = proxy.size.width
            HStack(spacing: side * 0.07) {
                ForEach(heights.indices, id: \.self) { index in
                    Capsule()
                        .fill(MurmurTheme.Colors.accent)
                        .frame(width: side * 0.10, height: side * heights[index] * 1.6)
                }
            }
            .frame(width: side, height: side)
        }
    }
}
