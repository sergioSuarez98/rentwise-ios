import SwiftUI

/// Standard empty state: icon, title and supporting message.
struct EmptyStateView: View {
    let systemImage: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            Text(message)
        }
    }
}

#Preview {
    EmptyStateView(
        systemImage: "house",
        title: "No properties yet",
        message: "Import a listing URL or add one manually to get started."
    )
}
