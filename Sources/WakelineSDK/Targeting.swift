import Foundation

/// Client-side targeting + trigger evaluation — a faithful port of the web SDK's
/// `targeting.ts` so a flow targets identically on web and native.
enum Targeting2 {

    static func matches(_ t: Targeting, isLoggedIn: Bool, traits: [String: JSONValue]) -> Bool {
        let audience = t.audience ?? "all"
        if audience == "logged_in" && !isLoggedIn { return false }
        if audience == "anonymous" && isLoggedIn { return false }

        let rules = t.rules ?? []
        if rules.isEmpty { return true }

        let results = rules.map { evalRule($0, traits: traits) }
        return (t.match ?? "all") == "any" ? results.contains(true) : !results.contains(false)
    }

    static func evalRule(_ rule: TargetingRule, traits: [String: JSONValue]) -> Bool {
        let actual = traits[rule.trait]
        let expected = rule.value
        switch rule.op {
        case "exists":
            if let a = actual, a != .null { return true }
            return false
        case "eq":
            return equalish(actual, expected)
        case "neq":
            return !equalish(actual, expected)
        case "in":
            if case .array(let arr)? = expected { return arr.contains { equalish(actual, $0) } }
            return false
        case "nin":
            if case .array(let arr)? = expected { return !arr.contains { equalish(actual, $0) } }
            return false
        case "contains":
            guard let a = actual?.stringValue, let e = expected else { return false }
            return a.contains(e.asString)
        case "gt":
            guard let a = actual?.doubleValue, let e = expected?.doubleValue else { return false }
            return a > e
        case "lt":
            guard let a = actual?.doubleValue, let e = expected?.doubleValue else { return false }
            return a < e
        case "after":
            guard let a = date(actual), let e = date(expected) else { return false }
            return a > e
        case "before":
            guard let a = date(actual), let e = date(expected) else { return false }
            return a < e
        default:
            return false
        }
    }

    /// page_load fires on launch; url_match against the current "screen" name;
    /// event/manual/element_click are started explicitly, not by the loop.
    static func triggerFires(_ trigger: Trigger, screen: String?) -> Bool {
        switch trigger.kind {
        case "page_load": return true
        case "url_match": return matchUrl(trigger.urlPattern ?? "*", path: screen ?? "")
        default: return false
        }
    }

    /// Minimal glob: `*` matches any run of characters. Matched against the
    /// screen name the host app passes to `Wakeline.screen(_:)`.
    static func matchUrl(_ pattern: String, path: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: pattern)
            .replacingOccurrences(of: "\\*", with: ".*")
        guard let re = try? NSRegularExpression(pattern: "^" + escaped + "$") else { return false }
        let range = NSRange(path.startIndex..., in: path)
        return re.firstMatch(in: path, range: range) != nil
    }

    // MARK: - helpers

    private static func equalish(_ a: JSONValue?, _ b: JSONValue?) -> Bool {
        guard let a = a, let b = b else { return false }
        if a == b { return true }
        // numeric tolerance (e.g. int vs double from JSON)
        if let da = a.doubleValue, let db = b.doubleValue { return da == db }
        return a.asString == b.asString
    }

    private static func date(_ v: JSONValue?) -> Date? {
        guard let s = v?.asString, !s.isEmpty else { return nil }
        if let d = ISO8601DateFormatter().date(from: s) { return d }
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.date(from: s)
    }
}
