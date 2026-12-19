import SwiftUI
import EarStudioCore
import EarStudioSession

public struct SoundPresetsView: View {
    @ObservedObject private var session: DeviceSession
    #if os(macOS)
    @Environment(\.dismiss) private var dismiss
    #endif

    public init(session: DeviceSession) { self.session = session }

    public var body: some View {
        #if os(macOS)
        PresetSheet(title: "Sound presets") {
            Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
        } content: {
            if !session.canEdit {
                Text("Connect your ES100 to apply a sound preset.").foregroundStyle(.secondary)
            } else {
                activationNote
                if let message = session.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
            }
            List { presetRows }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .background(StudioTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        #else
        List {
            Section { presetRows } header: { activationNote }
        }
        .navigationTitle("Sound presets")
        #endif
    }

    @ViewBuilder private var activationNote: some View {
        if session.canApplyPreset && !session.state.eqEnabled {
            Text("Selecting a preset will enable the equalizer.")
                .font(.footnote).fontWeight(.regular).textCase(nil)
                .foregroundStyle(.secondary)
        }
    }

    private var presetRows: some View {
        ForEach(FactoryEQPreset.all) { preset in
            let selected = session.isSelected(preset)
            Button { session.applyFactoryPreset(preset) } label: {
                HStack {
                    Text(preset.name)
                    Spacer()
                    if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                #if os(macOS)
                .padding(.vertical, 6)
                #endif
                .contentShape(Rectangle())
                .foregroundStyle(selected ? StudioTheme.green : Color.primary)
            }
            #if os(macOS)
            .buttonStyle(.plain)
            #endif
            .accessibilityValue(selected ? "Selected" : "")
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("presets.factory.\(preset.id)")
            .disabled(!session.canApplyPreset)
        }
    }
}
