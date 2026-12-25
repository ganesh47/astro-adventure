import SwiftUI

extension View {
    /// Cyan touch actions need dark labels; tvOS keeps its native focus appearance.
    @ViewBuilder
    func touchProminentContrast() -> some View {
        #if os(iOS)
            self.tint(.cyan).foregroundStyle(.black)
        #else
            self
        #endif
    }
}
