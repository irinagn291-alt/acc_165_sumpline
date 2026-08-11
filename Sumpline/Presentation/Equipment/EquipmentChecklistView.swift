import SwiftUI

struct EquipmentChecklistView: View {
    let container: SumContainer
    @State private var items: [SurveyEquipmentItem] = []

    private var categories: [String] {
        Array(Set(items.map(\.category))).sorted()
    }

    var body: some View {
        List {
            ForEach(categories, id: \.self) { category in
                Section {
                    ForEach(items.filter { $0.category == category }) { item in
                        Toggle(isOn: binding(for: item)) {
                            Text(item.name)
                                .font(SumplineFace.banner(14))
                                .foregroundStyle(SumplineInk.chalk)
                        }
                        .tint(SumplineInk.limestone)
                        .listRowBackground(SumplineInk.segmentEdge.opacity(0.4))
                    }
                } header: {
                    Text(category.uppercased())
                        .font(SumplineFace.banner(10))
                        .tracking(0.6)
                        .foregroundStyle(SumplineInk.chalk.opacity(0.45))
                }
            }
            if items.isEmpty {
                Text("Nothing packed yet.")
                    .font(SumplineFace.banner(12))
                    .foregroundStyle(SumplineInk.chalk.opacity(0.5))
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(SumplineInk.wetDark)
        .task { await reload() }
    }

    private func binding(for item: SurveyEquipmentItem) -> Binding<Bool> {
        Binding(
            get: { item.isPacked },
            set: { packed in
                Task {
                    var updated = item
                    updated.isPacked = packed
                    try? await container.equipmentRepository.save(updated)
                    await reload()
                }
            }
        )
    }

    private func reload() async {
        items = ((try? await container.equipmentRepository.fetchAll()) ?? [])
            .sorted { $0.name < $1.name }
    }
}

#if DEBUG
#Preview {
    EquipmentChecklistView(container: .preview())
        .background(SumplineInk.wetDark)
}
#endif
