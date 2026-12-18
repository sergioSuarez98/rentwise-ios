import SwiftUI

/// Selectable filter chip used across feed and preferences screens.
struct FilterChip: View {
    let title: LocalizedStringKey
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.rwLabel)
                .foregroundStyle(isSelected ? .white : .rwTextSecondary)
                .padding(.horizontal, RWSpacing.l)
                .padding(.vertical, RWSpacing.s + 2)
                .background(isSelected ? .rwAccent : .rwSurfaceMuted, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    HStack {
        FilterChip(title: "Score", isSelected: true, action: {})
        FilterChip(title: "Precio", isSelected: false, action: {})
        FilterChip(title: "Recientes", isSelected: false, action: {})
    }
    .padding()
}
