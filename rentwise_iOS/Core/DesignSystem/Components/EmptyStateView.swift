import SwiftUI

/// Standard empty state: icon, title and supporting message.
/// `message` is a `Text` so callers can pass either a localized key
/// (string literal) or dynamic content (`Text(verbatim:)`).
struct EmptyStateView: View {
    let systemImage: String
    let title: LocalizedStringKey
    let message: Text

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            message
        }
    }
}

#Preview {
    EmptyStateView(
        systemImage: "house",
        title: "No properties yet",
        message: Text("Import a listing URL or add one manually to get started.")
    )
}
