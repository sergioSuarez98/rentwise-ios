import SwiftUI

/// Card surface: white/system background, card radius and soft shadow,
/// as defined by the Clean Native style guide.
private struct RWCardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.rwSurface, in: .rect(cornerRadius: RWRadius.card))
            .shadow(color: .black.opacity(0.09), radius: 18, x: 0, y: 4)
    }
}

extension View {
    func rwCardStyle() -> some View {
        modifier(RWCardStyle())
    }
}
