import SwiftUI

/// Native modal / slideout card. Used for MODAL and SLIDEOUT, and as a sensible
/// fallback for step types the native renderer doesn't yet specialize.
struct ModalView: View {
    let step: StepConfig
    let theme: WakelineTheme
    @ObservedObject var presenter: Presenter

    private var c: StepContent { step.content }

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .frame(maxWidth: 360)
        .background(theme.background)
        .clipShape(RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 40, x: 0, y: 24)
        .padding(24)
    }

    private var content: some View {
        VStack(alignment: alignment, spacing: 12) {
            if c.dismissible != false {
                HStack {
                    Spacer()
                    Button(action: presenter.dismiss) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(theme.textColor.opacity(0.4))
                    }
                }
                .padding(.bottom, -8)
            }

            if let media = c.media, media.type == "image", let url = URL(string: media.url) {
                AsyncImage(url: url) { img in
                    img.resizable().aspectRatio(contentMode: .fit)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 10).fill(theme.textColor.opacity(0.06)).frame(height: 120)
                }
                .frame(maxHeight: 160)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if let eyebrow = c.eyebrow, !eyebrow.isEmpty {
                Text(eyebrow.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1)
                    .foregroundColor(theme.accent)
            }
            if let title = c.title, !title.isEmpty {
                Text(title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(theme.textColor)
                    .multilineTextAlignment(textAlign)
            }
            if let body = bodyText, !body.isEmpty {
                Text(body)
                    .font(.system(size: 15))
                    .foregroundColor(theme.textColor.opacity(0.7))
                    .multilineTextAlignment(textAlign)
                    .fixedSize(horizontal: false, vertical: true)
            }

            buttons
            progressDots
        }
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
        .padding(24)
    }

    @ViewBuilder private var buttons: some View {
        let list = c.buttons ?? defaultButtons
        if !list.isEmpty {
            HStack(spacing: 10) {
                ForEach(Array(list.enumerated()), id: \.offset) { _, b in
                    Button { presenter.handle(action: b.action, url: b.url) } label: {
                        Text(b.label)
                            .font(.system(size: 14, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                    }
                    .foregroundColor(b.style == "ghost" ? theme.textColor.opacity(0.7) : .white)
                    .background(b.style == "ghost" ? Color.clear : theme.accent)
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.buttonRadius())
                            .stroke(theme.textColor.opacity(b.style == "ghost" ? 0.18 : 0), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: theme.buttonRadius()))
                }
            }
            .padding(.top, 4)
        }
    }

    @ViewBuilder private var progressDots: some View {
        let (cur, total) = presenter.progress
        if total > 1 {
            HStack(spacing: 6) {
                ForEach(0..<total, id: \.self) { i in
                    Capsule()
                        .fill(i == cur - 1 ? theme.accent : theme.textColor.opacity(0.15))
                        .frame(width: i == cur - 1 ? 18 : 6, height: 6)
                }
            }
            .padding(.top, 4)
        }
    }

    private var bodyText: String? { c.body ?? c.text }

    private var defaultButtons: [StepButton] {
        [StepButton(label: presenter.isLast ? "Got it" : "Next",
                    action: presenter.isLast ? "complete" : "next", url: nil, style: "primary")]
    }

    private var alignment: HorizontalAlignment { c.align == "center" ? .center : .leading }
    private var textAlign: TextAlignment { c.align == "center" ? .center : .leading }
}
