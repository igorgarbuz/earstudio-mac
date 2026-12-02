import SwiftUI
import EarStudioCore
import EarStudioSession

public struct SoundPresetsView: View {
    @ObservedObject private var session: DeviceSession
    public init(session: DeviceSession) { self.session = session }

    public var body: some View {
        List {
            ForEach(FactoryEQPreset.all) { preset in
                let selected = session.isSelected(preset)
                Button { session.applyFactoryPreset(preset) } label: {
                    HStack {
                        Text(preset.name)
                        Spacer()
                        if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                    }.contentShape(Rectangle())
                }
                .accessibilityValue(selected ? "Selected" : "")
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("presets.factory.\(preset.id)")
                .disabled(!session.available(.eq, .allGains))
            }
        }
        .safeAreaInset(edge: .bottom) {
            Text("Applying a sound preset replaces the current EQ curve.")
                .font(.footnote).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding().background(.bar)
        }
        .navigationTitle("Sound presets")
    }
}
