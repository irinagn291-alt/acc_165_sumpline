import Foundation

enum SumplineLens: String, CaseIterable, Identifiable {
    case profile
    case plan
    case legs

    var id: String { rawValue }

    var title: String {
        switch self {
        case .profile: return "Profile"
        case .plan: return "Plan"
        case .legs: return "Legs"
        }
    }
}

enum NotebookLeaf: String, CaseIterable, Identifiable {
    case trips
    case closure
    case network
    case rigging
    case caves
    case kit
    case guide
    case setup

    var id: String { rawValue }

    var title: String {
        switch self {
        case .trips: return "Trips"
        case .closure: return "Closure"
        case .network: return "Network"
        case .rigging: return "Rigging"
        case .caves: return "Caves"
        case .kit: return "Kit"
        case .guide: return "Guide"
        case .setup: return "Setup"
        }
    }
}

struct StationFocus: Identifiable, Hashable {
    let id: String
}

@MainActor
final class SumplineNavigator: ObservableObject {
    @Published var lens: SumplineLens = .profile
    @Published var leaf: NotebookLeaf = .trips
    @Published var notebookOpen = false
    @Published var focus: StationFocus?
    @Published var caveID: UUID?
    @Published var caves: [CaveRecord] = []
    @Published var caveDigests: [SurveyDigest] = []
}
