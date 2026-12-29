import SwiftUI

struct EntityListView: View {
    @EnvironmentObject var client: HAClient
    @Binding var showSettings: Bool
    @State private var search = ""

    private var filtered: [HAEntity] {
        guard !search.isEmpty else { return client.entities }
        let q = search.lowercased()
        return client.entities.filter {
            $0.name.lowercased().contains(q) || $0.entityId.lowercased().contains(q)
        }
    }

    /// Entities bucketed into sections, main domains first.
    private var grouped: [(DomainGroup, [HAEntity])] {
        let buckets = Dictionary(grouping: filtered, by: DomainGroup.group(for:))
        return DomainGroup.allCases.compactMap { group in
            guard let items = buckets[group], !items.isEmpty else { return nil }
            return (group, items)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(grouped, id: \.0) { group, items in
                    Section {
                        ForEach(items) { entity in
                            NavigationLink(value: entity) {
                                EntityRow(entity: entity)
                            }
                        }
                    } header: {
                        Text(group.title)
                    }
                }
            }
            .overlay {
                if client.entities.isEmpty && !client.isLoading {
                    ContentUnavailableView(
                        "No entities",
                        systemImage: "house",
                        description: Text(client.lastError ?? "Pull to refresh, or check your connection in Settings.")
                    )
                }
            }
            .refreshable { await client.refresh() }
            .searchable(text: $search, prompt: "Search devices")
            .navigationTitle("Smart Home")
            .navigationDestination(for: HAEntity.self) { entity in
                EntityDetailView(entity: entity)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if let err = client.lastError {
                        Text(err)
                            .font(.caption2)
                            .foregroundStyle(.orange)
                            .lineLimit(1)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task { await client.refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(client.isLoading)

                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gear")
                    }
                }
            }
        }
    }
}

struct EntityRow: View {
    let entity: HAEntity

    private var symbol: String {
        switch entity.domain {
        case "climate": return "thermometer.medium"
        case "water_heater": return "drop.thermometer"
        case "vacuum": return "wind"
        case "washer": return "washer"
        case "switch": return "switch.2"
        case "light": return "lightbulb"
        case "fan": return "fan"
        case "sensor": return "dot.viewfinder"
        case "binary_sensor": return "circle.hexagongrid"
        default: return "questionmark.circle"
        }
    }

    private var stateColor: Color {
        switch entity.state {
        case "on", "playing", "heating", "docking", "cleaning", "returning", "washing", "paused":
            return .green
        case "off", "idle", "standby", "unavailable", "unknown":
            return .secondary
        default:
            return .blue
        }
    }

    var body: some View {
        HStack {
            Image(systemName: symbol)
                .foregroundStyle(stateColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(entity.name)
                    .font(.body)
                Text(entity.entityId)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            Text(entity.state.capitalized)
                .font(.callout)
                .foregroundStyle(stateColor)
        }
    }
}