import SwiftUI

/// Resolved visual theme for a step — project brand merged with any per-flow
/// theme override, then per-step content overrides. Mirrors the cascade the web
/// renderer applies (project → guide → step).
struct WakelineTheme {
    var accent: Color = Color(hex: "#6D28D9") ?? .purple
    var textColor: Color = Color(hex: "#16121F") ?? .primary
    var background: Color = .white
    var cornerRadius: CGFloat = 16
    var buttonShape: String = "default"     // sharp | default | round
    var backdropOpacity: Double = 0.3

    static func resolve(project: [String: JSONValue],
                        flow: [String: JSONValue]?,
                        content: StepContent) -> WakelineTheme {
        var merged = project
        if let flow { for (k, v) in flow { merged[k] = v } }

        var t = WakelineTheme()
        if let c = color(merged, ["accent", "primary", "primaryColor", "brandColor"]) { t.accent = c }
        if let c = color(merged, ["textColor", "text"]) { t.textColor = c }
        if let c = color(merged, ["bgColor", "background", "surface"]) { t.background = c }
        if let r = number(merged, ["radius", "cornerRadius"]) { t.cornerRadius = CGFloat(r) }
        if let s = merged["buttonShape"]?.stringValue { t.buttonShape = s }
        if let o = number(merged, ["backdropOpacity"]) { t.backdropOpacity = clampOpacity(o) }

        // Per-step content overrides win.
        if let c = content.accent.flatMap({ Color(hex: $0) }) { t.accent = c }
        if let c = content.bgColor.flatMap({ Color(hex: $0) }) { t.background = c }
        if let c = content.textColor.flatMap({ Color(hex: $0) }) { t.textColor = c }
        if let r = content.radius { t.cornerRadius = CGFloat(r) }
        if let s = content.buttonShape { t.buttonShape = s }
        if let o = content.backdropOpacity { t.backdropOpacity = clampOpacity(o) }
        return t
    }

    /// Button corner radius derived from the chosen shape.
    func buttonRadius() -> CGFloat {
        switch buttonShape {
        case "sharp": return 0
        case "round": return 999
        default: return 10
        }
    }

    private static func color(_ dict: [String: JSONValue], _ keys: [String]) -> Color? {
        for k in keys { if let s = dict[k]?.stringValue, let c = Color(hex: s) { return c } }
        return nil
    }
    private static func number(_ dict: [String: JSONValue], _ keys: [String]) -> Double? {
        for k in keys { if let n = dict[k]?.doubleValue { return n } }
        return nil
    }
    private static func clampOpacity(_ o: Double) -> Double {
        // Accept either 0–1 or 0–100.
        let v = o > 1 ? o / 100.0 : o
        return min(max(v, 0), 1)
    }
}

extension Color {
    /// Parse `#RGB`, `#RRGGBB`, or `#RRGGBBAA`.
    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        guard let int = UInt64(s, radix: 16) else { return nil }
        let r, g, b, a: Double
        switch s.count {
        case 6:
            r = Double((int >> 16) & 0xff) / 255
            g = Double((int >> 8) & 0xff) / 255
            b = Double(int & 0xff) / 255
            a = 1
        case 8:
            r = Double((int >> 24) & 0xff) / 255
            g = Double((int >> 16) & 0xff) / 255
            b = Double((int >> 8) & 0xff) / 255
            a = Double(int & 0xff) / 255
        default:
            return nil
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
