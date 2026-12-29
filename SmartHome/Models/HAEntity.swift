import Foundation

// MARK: - Loose JSON value (Home Assistant attributes are heterogeneous)

enum JSONValue: Decodable, Encodable, Hashable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([JSONValue])
    case object([String: JSONValue])
    case null

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let v = try? container.decode(Bool.self) {
            self = .bool(v)
        } else if let v = try? container.decode(Int.self) {
            self = .int(v)
        } else if let v = try? container.decode(Double.self) {
            self = .double(v)
        } else if let v = try? container.decode(String.self) {
            self = .string(v)
        } else if let v = try? container.decode([JSONValue].self) {
            self = .array(v)
        } else if let v = try? container.decode([String: JSONValue].self) {
            self = .object(v)
        } else {
            self = .null
        }
    }

    var stringValue: String? {
        switch self {
        case .string(let s): return s
        case .int(let i): return String(i)
        case .double(let d): return String(d)
        case .bool(let b): return b ? "on" : "off"
        default: return nil
        }
    }

    var doubleValue: Double? {
        switch self {
        case .int(let i): return Double(i)
        case .double(let d): return d
        default: return nil
        }
    }

    /// Best-effort display string for attribute tables.
    var display: String {
        switch self {
        case .string(let s): return s
        case .int(let i): return String(i)
        case .double(let d): return d.formatted()
        case .bool(let b): return b ? "on" : "off"
        case .null: return "—"
        case .array: return "list"
        case .object: return "object"
        }
    }
}

extension JSONValue: Encodable {
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let v): try container.encode(v)
        case .int(let v): try container.encode(v)
        case .double(let v): try container.encode(v)
        case .bool(let v): try container.encode(v)
        case .array(let v): try container.encode(v)
        case .object(let v): try container.encode(v)
        case .null: try container.encodeNil()
        }
    }
}

// MARK: - Entity

struct HAEntity: Decodable, Identifiable, Hashable {
    let entityId: String
    let state: String
    let attributes: [String: JSONValue]

    var id: String { entityId }

    var domain: String {
        String(entityId.split(separator: ".").first ?? "")
    }

    var name: String {
        attributes["friendly_name"]?.stringValue ?? entityId
    }

    var temperature: Double? {
        attributes["current_temperature"]?.doubleValue
    }

    var targetTemperature: Double? {
        attributes["temperature"]?.doubleValue
    }

    var lastChanged: String? {
        attributes["last_changed"]?.stringValue
    }
}

// MARK: - Domain grouping

enum DomainGroup: String, CaseIterable, Identifiable {
    case climate = "climate"
    case waterHeater = "water_heater"
    case vacuum = "vacuum"
    case washer = "washer"
    case other = "other"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .climate: return "Heating & Climate"
        case .waterHeater: return "Water Heating"
        case .vacuum: return "Vacuums"
        case .washer: return "Washing Machines"
        case .other: return "Other"
        }
    }

    static func group(for entity: HAEntity) -> DomainGroup {
        switch entity.domain {
        case "climate": return .climate
        case "water_heater": return .waterHeater
        case "vacuum": return .vacuum
        case "washer": return .washer
        default: return .other
        }
    }
}