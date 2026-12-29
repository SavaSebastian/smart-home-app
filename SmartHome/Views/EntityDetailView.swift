import SwiftUI

struct EntityDetailView: View {
    let entity: HAEntity
    @EnvironmentObject var client: HAClient

    private var group: DomainGroup { DomainGroup.group(for: entity) }

    var body: some View {
        List {
            Section("Status") {
                LabeledContent("State", value: entity.state.capitalized)
                LabeledContent("Entity", value: entity.entityId)
                if let changed = entity.lastChanged {
                    LabeledContent("Updated", value: changed)
                }
            }

            switch group {
            case .climate, .waterHeater:
                TemperatureSection(entity: entity)
            case .vacuum:
                VacuumSection(entity: entity)
            case .washer:
                WasherSection(entity: entity)
            case .other:
                GenericSection(entity: entity)
            }

            Section("Attributes") {
                ForEach(entity.attributes.keys.sorted().filter { !$0.hasPrefix("__") }, id: \.self) { key in
                    if let value = entity.attributes[key]?.display {
                        LabeledContent(key, value: value)
                    }
                }
            }
        }
        .navigationTitle(entity.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Temperature control (climate / water_heater)

private struct TemperatureSection: View {
    let entity: HAEntity
    @EnvironmentObject var client: HAClient
    @State private var busy = false
    @State private var mode = ""

    private var availableModes: [String] {
        (entity.attributes["hvac_modes"]?.array ?? []).compactMap { $0.stringValue }
    }

    private var currentMode: String {
        entity.attributes["hvac_mode"]?.stringValue ?? ""
    }

    private func fmt(_ v: Double) -> String {
        v.formatted(.number.precision(.fractionLength(1))) + "°"
    }

    var body: some View {
        Section("Temperature") {
            if let current = entity.temperature {
                LabeledContent("Current", value: fmt(current))
            }
            HStack {
                Text("Target")
                    .font(.headline)
                Spacer()
                Button { adjust(-0.5) } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title)
                }
                .disabled(busy || entity.targetTemperature == nil)

                Text(entity.targetTemperature.map(fmt) ?? "—")
                    .font(.title2.monospacedDigit())
                    .frame(minWidth: 64)

                Button { adjust(0.5) } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title)
                }
                .disabled(busy || entity.targetTemperature == nil)
            }
        }

        if !availableModes.isEmpty {
            Section("Mode") {
                Picker("Mode", selection: $mode) {
                    ForEach(availableModes, id: \.self) { m in
                        Text(m.capitalized).tag(m)
                    }
                }
                .pickerStyle(.menu)
                .disabled(busy)
                .onChange(of: mode) { _, newValue in
                    guard !newValue.isEmpty, newValue != currentMode else { return }
                    setMode(newValue)
                }
                .onChange(of: currentMode) { _, newValue in
                    if !newValue.isEmpty, newValue != mode { mode = newValue }
                }
            }
        }
    }

    private func setMode(_ newValue: String) {
        busy = true
        Task {
            try? await client.callService(
                domain: entity.domain,
                service: "set_hvac_mode",
                entityId: entity.entityId,
                extra: ["hvac_mode": .string(newValue)]
            )
            busy = false
        }
    }

    private func adjust(_ delta: Double) {
        guard let current = entity.targetTemperature else { return }
        let target = min(35, max(5, current + delta))
        busy = true
        Task {
            try? await client.callService(
                domain: entity.domain,
                service: "set_temperature",
                entityId: entity.entityId,
                extra: ["temperature": .double(target)]
            )
            busy = false
        }
    }
}

// MARK: - Vacuum controls

private struct VacuumSection: View {
    let entity: HAEntity
    @EnvironmentObject var client: HAClient
    @State private var busy = false

    var body: some View {
        Section("Controls") {
            HStack(spacing: 12) {
                Button("Start / Resume") { call("turn_on") }
                Button("Pause") { call("pause") }
                Button("Dock") { call("return_to_base") }
            }
            .buttonStyle(.bordered)
            .frame(maxWidth: .infinity)
            .disabled(busy)
        }
    }

    private func call(_ service: String) {
        busy = true
        Task {
            try? await client.callService(
                domain: entity.domain,
                service: service,
                entityId: entity.entityId
            )
            busy = false
        }
    }
}

// MARK: - Washer (status-first; services vary by integration)

private struct WasherSection: View {
    let entity: HAEntity

    var body: some View {
        Section("Washer") {
            if let program = entity.attributes["program"]?.display ?? entity.attributes["program_mode"]?.display {
                LabeledContent("Program", value: program)
            }
            if let remaining = entity.attributes["remaining_time"]?.display {
                LabeledContent("Time left", value: remaining)
            }
            Text("Cycle controls depend on your washer's integration — the most useful actions usually live in Home Assistant itself for now.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Generic on/off

private struct GenericSection: View {
    let entity: HAEntity
    @EnvironmentObject var client: HAClient

    private var switchable: Bool {
        ["switch", "light", "fan", "input_boolean", "humidifier", "siren"].contains(entity.domain)
    }

    var body: some View {
        if switchable {
            Section("Controls") {
                HStack(spacing: 12) {
                    Button("Turn on") { call("turn_on") }
                    Button("Turn off") { call("turn_off") }
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func call(_ service: String) {
        Task {
            try? await client.callService(
                domain: "homeassistant",
                service: service,
                entityId: entity.entityId
            )
        }
    }
}