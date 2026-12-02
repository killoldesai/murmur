import SwiftUI
import MurmurCore
import MurmurUI

/// Settings > Summary model: download or delete the optional summary model that stands in for
/// Apple Intelligence on devices without it.
struct SummaryModelScreen: View {
    let manager: SummaryModelManager
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    var body: some View {
        ZStack {
            MurmurTheme.Colors.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        HeaderCircleButton(symbol: "chevron.left", label: "Back to settings") { dismiss() }
                        Spacer()
                    }
                    .padding(.top, 8)
                    Text("Summary model")
                        .font(MurmurTheme.Fonts.largeTitle)
                        .foregroundStyle(MurmurTheme.Colors.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("Summaries and action items are written by a small model that runs on this device. Nothing is uploaded, and it works offline once it’s downloaded.")
                        .font(MurmurTheme.Fonts.body)
                        .foregroundStyle(MurmurTheme.Colors.textSecondary)

                    card
                    Text(manager.model.credit)
                        .font(.footnote)
                        .foregroundStyle(MurmurTheme.Colors.textTertiary)
                }
                .padding(.horizontal, MurmurTheme.Metrics.screenPadding)
                .padding(.bottom, 24)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog("Delete the summary model?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { manager.delete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This frees \(manager.model.sizeText). You can download it again later. Summaries you already made stay.")
        }
    }

    @ViewBuilder
    private var card: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch manager.state {
            case .ready:
                Label("Downloaded (\(manager.model.sizeText))", systemImage: "checkmark.circle.fill")
                    .font(MurmurTheme.Fonts.headline)
                    .foregroundStyle(MurmurTheme.Colors.textPrimary)
                SecondaryButton("Delete model", systemImage: "trash") { confirmDelete = true }
            case .downloading(let fraction):
                HStack(spacing: 16) {
                    ProgressRing(progress: fraction, lineWidth: 6).frame(width: 56, height: 56)
                    Text("Downloading… \(Int(fraction * 100)) percent")
                        .font(MurmurTheme.Fonts.headline)
                        .foregroundStyle(MurmurTheme.Colors.textPrimary)
                    Spacer(minLength: 0)
                }
                SecondaryButton("Cancel", systemImage: "xmark") { manager.cancel() }
            case .failed(let message):
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(MurmurTheme.Colors.record)
                    .accessibilityLabel("Error: \(message)")
                PrimaryButton("Try again", systemImage: "arrow.clockwise") { manager.start() }
            case .notDownloaded:
                Text("Not downloaded (\(manager.model.sizeText))")
                    .font(MurmurTheme.Fonts.headline)
                    .foregroundStyle(MurmurTheme.Colors.textPrimary)
                if manager.isSupported {
                    PrimaryButton("Download", systemImage: "arrow.down.circle") { manager.start() }
                } else {
                    Text("This device doesn’t have enough memory to run it.")
                        .font(.footnote)
                        .foregroundStyle(MurmurTheme.Colors.textSecondary)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .murmurCard()
    }
}
