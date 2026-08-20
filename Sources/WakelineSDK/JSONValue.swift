import Foundation

/// A type-safe JSON value used for the dynamic parts of the wire format —
/// user traits, event props, and theme settings — that aren't a fixed shape.
/// Codable both ways, and bridgeable to/from `Any` so callers can pass plain
/// Swift dictionaries to `identify`/`track`.
public enum JSONValue: Codable, Equatable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([JSONValue])
    case object([String: JSONValue])
    case null

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() {
            self = .null
        } else if let b = try? c.decode(Bool.self) {
            self = .bool(b)
        } else if let i = try? c.decode(Int.self) {
            self = .int(i)
        } else if let d = try? c.decode(Double.self) {
            self = .double(d)
        } else if let s = try? c.decode(String.self) {
            self = .string(s)
        } else if let a = try? c.decode([JSONValue].self) {
            self = .array(a)
        } else if let o = try? c.decode([String: JSONValue].self) {
            self = .object(o)
        } else {
            self = .null
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .string(let s): try c.encode(s)
        case .int(let i): try c.encode(i)
        case .double(let d): try c.encode(d)
        case .bool(let b): try c.encode(b)
        case .array(let a): try c.encode(a)
        case .object(let o): try c.encode(o)
        case .null: try c.encodeNil()
        }
    }

    // MARK: - Bridging

    /// Build from a loosely-typed value (e.g. from a caller's `[String: Any]`).
    public init(_ any: Any?) {
        switch any {
        case nil, is NSNull:
            self = .null
        case let v as JSONValue:
            self = v
        case let v as Bool:
            self = .bool(v)
        case let v as Int:
            self = .int(v)
        case let v as Int64:
            self = .int(Int(v))
        case let v as Double:
            self = .double(v)
        case let v as Float:
            self = .double(Double(v))
        case let v as String:
            self = .string(v)
        case let v as Date:
            self = .string(ISO8601DateFormatter().string(from: v))
        case let v as [Any]:
            self = .array(v.map(JSONValue.init))
        case let v as [String: Any]:
            self = .object(v.mapValues(JSONValue.init))
        case let v as NSNumber:
            // NSNumber can be bool or numeric; disambiguate by objCType.
            if CFGetTypeID(v) == CFBooleanGetTypeID() { self = .bool(v.boolValue) }
            else if v.stringValue.contains(".") { self = .double(v.doubleValue) }
            else { self = .int(v.intValue) }
        default:
            self = .null
        }
    }

    /// The underlying string, if this is a string.
    public var stringValue: String? { if case .string(let s) = self { return s }; return nil }

    /// A best-effort Double for numeric comparisons.
    public var doubleValue: Double? {
        switch self {
        case .int(let i): return Double(i)
        case .double(let d): return d
        case .string(let s): return Double(s)
        case .bool(let b): return b ? 1 : 0
        default: return nil
        }
    }

    /// A human-ish string rendering (used for `contains`, display, etc.).
    public var asString: String {
        switch self {
        case .string(let s): return s
        case .int(let i): return String(i)
        case .double(let d): return String(d)
        case .bool(let b): return String(b)
        case .null: return ""
        case .array, .object:
            let data = try? JSONEncoder().encode(self)
            return data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
        }
    }
}

public extension Dictionary where Key == String, Value == Any {
    /// Convert a plain `[String: Any]` to the SDK's typed trait/prop map.
    func toJSONValues() -> [String: JSONValue] { mapValues(JSONValue.init) }
}
