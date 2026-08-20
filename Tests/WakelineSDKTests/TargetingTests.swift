import XCTest
@testable import WakelineSDK

final class TargetingTests: XCTestCase {

    private func rule(_ trait: String, _ op: String, _ value: JSONValue?) -> TargetingRule {
        TargetingRule(trait: trait, op: op, value: value)
    }

    func testOperators() {
        let traits: [String: JSONValue] = [
            "plan": .string("pro"),
            "logins": .int(12),
            "country": .string("US"),
            "signup": .string("2024-01-01"),
        ]
        XCTAssertTrue(Targeting2.evalRule(rule("plan", "eq", .string("pro")), traits: traits))
        XCTAssertFalse(Targeting2.evalRule(rule("plan", "eq", .string("free")), traits: traits))
        XCTAssertTrue(Targeting2.evalRule(rule("plan", "neq", .string("free")), traits: traits))
        XCTAssertTrue(Targeting2.evalRule(rule("logins", "gt", .int(5)), traits: traits))
        XCTAssertFalse(Targeting2.evalRule(rule("logins", "lt", .int(5)), traits: traits))
        XCTAssertTrue(Targeting2.evalRule(rule("country", "in", .array([.string("US"), .string("CA")])), traits: traits))
        XCTAssertTrue(Targeting2.evalRule(rule("country", "nin", .array([.string("DE")])), traits: traits))
        XCTAssertTrue(Targeting2.evalRule(rule("plan", "contains", .string("pr")), traits: traits))
        XCTAssertTrue(Targeting2.evalRule(rule("plan", "exists", nil), traits: traits))
        XCTAssertFalse(Targeting2.evalRule(rule("missing", "exists", nil), traits: traits))
        XCTAssertTrue(Targeting2.evalRule(rule("signup", "after", .string("2023-01-01")), traits: traits))
        XCTAssertTrue(Targeting2.evalRule(rule("signup", "before", .string("2025-01-01")), traits: traits))
    }

    func testAudienceAndMatch() {
        let pro: [String: JSONValue] = ["plan": .string("pro")]
        let anyRule = Targeting(audience: "all", match: "any",
                                rules: [rule("plan", "eq", .string("free")), rule("plan", "eq", .string("pro"))])
        XCTAssertTrue(Targeting2.matches(anyRule, isLoggedIn: true, traits: pro))

        let allRule = Targeting(audience: "all", match: "all",
                                rules: [rule("plan", "eq", .string("free")), rule("plan", "eq", .string("pro"))])
        XCTAssertFalse(Targeting2.matches(allRule, isLoggedIn: true, traits: pro))

        let loggedInOnly = Targeting(audience: "logged_in", match: nil, rules: nil)
        XCTAssertTrue(Targeting2.matches(loggedInOnly, isLoggedIn: true, traits: [:]))
        XCTAssertFalse(Targeting2.matches(loggedInOnly, isLoggedIn: false, traits: [:]))

        let anonOnly = Targeting(audience: "anonymous", match: nil, rules: nil)
        XCTAssertFalse(Targeting2.matches(anonOnly, isLoggedIn: true, traits: [:]))
    }

    func testUrlGlob() {
        XCTAssertTrue(Targeting2.matchUrl("/home", path: "/home"))
        XCTAssertTrue(Targeting2.matchUrl("/users/*", path: "/users/42"))
        XCTAssertTrue(Targeting2.matchUrl("*", path: "/anything"))
        XCTAssertFalse(Targeting2.matchUrl("/home", path: "/settings"))
    }

    func testFrequency() {
        let d = UserDefaults(suiteName: "wakeline.test.\(UUID().uuidString)")!
        let store = FrequencyStore(defaults: d)
        let once = FlowConfig(id: "f1", version: 1, type: "MODAL",
                              targeting: Targeting(audience: nil, match: nil, rules: nil),
                              trigger: Trigger(kind: "page_load", urlPattern: nil, eventName: nil),
                              frequency: .once, steps: [], theme: nil)
        XCTAssertTrue(store.canShow(once))
        store.markShown(once.id)
        XCTAssertFalse(store.canShow(once)) // ONCE: not again after seen

        let untilDone = FlowConfig(id: "f2", version: 1, type: "MODAL",
                                   targeting: once.targeting, trigger: once.trigger,
                                   frequency: .untilDone, steps: [], theme: nil)
        store.markShown(untilDone.id)
        XCTAssertTrue(store.canShow(untilDone)) // still shows until completed
        store.markCompleted(untilDone.id)
        XCTAssertFalse(store.canShow(untilDone))
    }

    func testJSONValueBridging() {
        let v = JSONValue(["a": 1, "b": "x", "c": true, "d": 1.5] as [String: Any])
        if case .object(let o) = v {
            XCTAssertEqual(o["a"], .int(1))
            XCTAssertEqual(o["b"], .string("x"))
            XCTAssertEqual(o["c"], .bool(true))
            XCTAssertEqual(o["d"], .double(1.5))
        } else {
            XCTFail("expected object")
        }
    }
}
