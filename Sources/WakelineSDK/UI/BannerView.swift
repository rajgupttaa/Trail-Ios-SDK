import SwiftUI

/// Native announcement banner pinned to the top or bottom of the screen.
/// Non-blocking — the app underneath stays interactive (passthrough window).
struct BannerView: View {
    let step: StepConfig
    let theme: WakelineTheme
    @ObservedObject var presenter: Presenter

    private var c: StepContent { step.content }
    private var isBottom: Bool { (c.position ?? "top").hasPrefix("bottom") }

    var body: some View {
        VStack {
            if isBottom { Spacer() }
            banner
            if !isBottom { Spacer() }
        }
        .ignoresSafeArea(edges: isBottom ? .bottom : .top)
    }

    private var banner: some View {
        HStack(spacing: 12) {
            if let icon = c.icon, !icon.isEmpty {
                Image(systemName: sfSymbol(icon))
                    .font(.system(size: 15, weight: .semibold))
            }
            Text(bannerText)
                .font(.system(size: 14, weight: .medium))
                .lineLimit(2)

            Spacer(minLength: 8)

            if let cta = c.buttons?.first {
                Button { presenter.handle(action: cta.action, url: cta.url) } label: {
                    Text(cta.label)
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color.white.opacity(0.22))
                        .clipShape(Capsule())
                }
            }
            if c.dismissible != false {
                Button(action: presenter.dismiss) {
                    Image(systemName: "xmark").font(.system(size: 12, weight: .bold))
                }
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .padding(isBottom ? .bottom : .top, 8)
        .frame(maxWidth: .infinity)
        .background(theme.accent)
    }

    private var bannerText: String { c.text ?? c.title ?? c.body ?? "" }

    /// Best-effort mapping of a few common icon names to SF Symbols.
    private func sfSymbol(_ name: String) -> String {
        switch name.lowercased() {
        case "sparkle", "sparkles", "star": return "sparkles"
        case "bell", "alert": return "bell.fill"
        case "info": return "info.circle.fill"
        case "gift": return "gift.fill"
        case "rocket": return "paperplane.fill"
        default: return "megaphone.fill"
        }
    }
}
