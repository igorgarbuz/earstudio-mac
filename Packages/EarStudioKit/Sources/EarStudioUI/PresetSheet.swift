#if os(macOS)
import SwiftUI

/// Keep actions visible even when the host window's toolbar is hidden.
struct PresetSheet<Action: View, Content: View>: View {
    let title: String
    var back: (() -> Void)? = nil
    @ViewBuilder let action: Action
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                if let back {
                    Button(action: back) { Image(systemName: "chevron.left") }
                        .accessibilityLabel("Back to headphone presets")
                        .keyboardShortcut("[", modifiers: .command)
                }
                Text(title).font(.title2.weight(.semibold)).lineLimit(2)
                Spacer()
                action
            }
            content
        }
        .padding(22)
        .frame(width: 540, height: 520)
        .background(StudioTheme.background)
    }
}
#endif
