import SwiftUI

/// Coordinator for the Dashboard flow: feed → property detail, plus the
/// URL import sheet. Owns its navigation path as value types; the root
/// coordinator only retains it.
@MainActor
@Observable
final class DashboardCoordinator {
    enum Destination: Hashable {
        case detail(id: UUID)
    }

    /// Modal presented from the feed toolbar. The created property id is
    /// delivered through the sheet completion so the coordinator can push
    /// the new detail.
    enum Sheet: Hashable, Identifiable {
        case importProperty

        var id: Self { self }
    }

    var path: [Destination] = []
    var activeSheet: Sheet?

    func showDetail(id: UUID) {
        path.append(.detail(id: id))
    }

    func showImport() {
        activeSheet = .importProperty
    }

    /// Called when the import sheet successfully creates a property:
    /// dismisses the sheet and opens the new detail.
    func didImportProperty(id: UUID) {
        activeSheet = nil
        showDetail(id: id)
    }

    func dismissSheet() {
        activeSheet = nil
    }
}
