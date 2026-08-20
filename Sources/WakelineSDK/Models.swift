import Foundation

// Codable mirror of the SDK wire types (see sdk/src/types.ts on the web side).
// Only the fields the native renderer needs are typed explicitly; the rest of a
// step's content is preserved loosely so nothing is lost.

public enum StepType: String, Codable {
    case modal = "MODAL"
    case tooltip = "TOOLTIP"
    case slideout = "SLIDEOUT"
    case banner = "BANNER"
    case hotspot = "HOTSPOT"
    case checklistItem = "CHECKLIST_ITEM"
    case survey = "SURVEY"

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = StepType(rawValue: raw) ?? .modal
    }
}

public struct StepButton: Codable {
    public let label: String
    public let action: String          // next | back | dismiss | complete | url | dont_show
    public let url: String?
    public let style: String?          // primary | ghost
}

public struct StepMedia: Codable {
    public let type: String            // image | video
    public let url: String
}

public struct StepColumn: Codable {
    public let icon: String?
    public let title: String?
    public let body: String?
    public let media: StepMedia?
}

public struct SurveySpec: Codable {
    public let kind: String            // nps | rating | choice | text
    public let question: String?
    public let options: [String]?
    public let min: Int?
    public let max: Int?
    public let lowLabel: String?
    public let highLabel: String?
}

public struct StepContent: Codable {
    public var title: String?
    public var body: String?
    public var text: String?
    public var eyebrow: String?
    public var badge: String?
    public var media: StepMedia?
    public var buttons: [StepButton]?
    public var align: String?
    public var layout: String?
    public var columns: [StepColumn]?
    public var survey: SurveySpec?
    public var dismissible: Bool?
    public var accent: String?
    public var bgColor: String?
    public var textColor: String?
    public var radius: Double?
    public var buttonShape: String?
    public var backdropOpacity: Double?
    public var position: String?       // banner: top | bottom | ...
    public var icon: String?
    public var marquee: Bool?
}

public struct StepConfig: Codable {
    public let id: String
    public let order: Int
    public let type: StepType
    public let content: StepContent
    public let selector: String?
    public let placement: String?
}

public struct TargetingRule: Codable {
    public let trait: String
    public let op: String              // eq|neq|in|nin|contains|gt|lt|before|after|exists
    public let value: JSONValue?
}

public struct Targeting: Codable {
    public let audience: String?       // all | logged_in | anonymous
    public let match: String?          // all | any
    public let rules: [TargetingRule]?
}

public struct Trigger: Codable {
    public let kind: String            // page_load | url_match | event | element_click | manual
    public let urlPattern: String?
    public let eventName: String?
}

public enum Frequency: String, Codable {
    case once = "ONCE"
    case everyVisit = "EVERY_VISIT"
    case untilDone = "UNTIL_DONE"

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = Frequency(rawValue: raw) ?? .everyVisit
    }
}

public struct FlowConfig: Codable {
    public let id: String
    public let version: Int
    public let type: String
    public let targeting: Targeting
    public let trigger: Trigger
    public let frequency: Frequency
    public let steps: [StepConfig]
    public let theme: [String: JSONValue]?
}

public struct ReplaySettings: Codable {
    public let enabled: Bool
    public let sampleRate: Int
    public let maskInputs: Bool
}

public struct ProjectConfig: Codable {
    public let id: String
    public let theme: [String: JSONValue]
    public let defaultLocale: String?
    public let locales: [String]?
}

public struct SdkConfigResponse: Codable {
    public let project: ProjectConfig
    public let flows: [FlowConfig]
    public let replay: ReplaySettings?
}

/// Per-user cross-device state returned by /api/sdk/state.
public struct UserState: Codable {
    public let state: [String: String]        // flowId -> completed|dismissed|suppressed
    public let items: [String: [String]]      // flowId -> [completed item ids]
}

// MARK: - Outgoing events

public enum WakelineEventType: String, Codable {
    case flowStarted = "FLOW_STARTED"
    case flowCompleted = "FLOW_COMPLETED"
    case flowDismissed = "FLOW_DISMISSED"
    case stepViewed = "STEP_VIEWED"
    case stepCompleted = "STEP_COMPLETED"
    case custom = "CUSTOM"
}

public struct OutgoingEvent: Codable {
    public let type: WakelineEventType
    public var flowId: String?
    public var stepId: String?
    public var name: String?
    public var props: [String: JSONValue]?
    public let ts: Int
    public let eventId: String

    public init(type: WakelineEventType, flowId: String? = nil, stepId: String? = nil,
                name: String? = nil, props: [String: JSONValue]? = nil) {
        self.type = type
        self.flowId = flowId
        self.stepId = stepId
        self.name = name
        self.props = props
        self.ts = Int(Date().timeIntervalSince1970 * 1000)
        self.eventId = UUID().uuidString
    }
}
