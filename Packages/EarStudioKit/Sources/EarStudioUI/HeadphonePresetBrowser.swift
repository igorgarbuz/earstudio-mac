import SwiftUI
import EarStudioCore
import EarStudioSession

public struct HeadphonePresetBrowser: View {
    @ObservedObject private var session: DeviceSession
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    public init(session: DeviceSession) { self.session = session }

    public var body: some View {
        NavigationStack {
            Group {
                switch HeadphoneCatalog.bundled {
                case .success(let catalog):
                    let terms = query.split(whereSeparator: \.isWhitespace)
                    let matches = terms.isEmpty ? catalog.models : catalog.models.filter { model in
                        terms.allSatisfy { model.name.localizedStandardContains(String($0)) }
                    }
                    List(matches) { model in
                        NavigationLink(model.name) {
                            HeadphoneDetail(model: model, session: session)
                        }
                    }
                    .overlay { if matches.isEmpty { ContentUnavailableView.search(text: query) } }
                    .searchable(text: $query, prompt: "Brand or model")
                case .failure:
                    ContentUnavailableView("Couldn’t load headphone presets", systemImage: "headphones")
                }
            }
            .navigationTitle("Headphone presets")
            .toolbar { Button("Done") { dismiss() } }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 470)
        #endif
    }
}

private struct HeadphoneDetail: View {
    let model: HeadphoneModel
    @ObservedObject var session: DeviceSession
    @State private var selection = 0

    var body: some View {
        let profile = model.profiles[selection]
        List {
            Section("Measurement") {
                Picker("Source", selection: $selection) {
                    ForEach(Array(model.profiles.enumerated()), id: \.element.id) { index, item in
                        Text(item.source + (item.recommended ? " · Recommended" : "")).tag(index)
                    }
                }
                .pickerStyle(.menu)
            }
            Section("Estimated correction") {
                EQChart(state: preview(profile), active: true)
                    .frame(height: 130)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: 8))
                LabeledContent("Preamp", value: "\(profile.preamp.formatted()) dB")
            }
            Section {
                Button("Apply headphone preset") { session.applyHeadphoneProfile(profile) }
                    .disabled(!session.canApplyHeadphoneProfile || session.pendingCount > 0)
                if session.matchesHeadphoneProfile(profile) {
                    Label(session.state.supportsQ ? "Matches current settings" : "Band gains and preamp match", systemImage: "checkmark")
                }
                if let message = session.message { Text(message).foregroundStyle(.secondary) }
            } footer: {
                if !session.canEdit {
                    Text("Connect your ES100 to apply this preset.")
                } else if !session.state.supportsQ {
                    Text("This firmware can apply the gains and preamp. Its filter width cannot be verified.")
                } else if !session.state.eqEnabled {
                    Text("EQ is bypassed. Enable it in the equalizer to hear the correction.")
                }
            }
            Section { Text("Presets by AutoEq · Jaakko Pasanen").font(.footnote) }
        }
        .navigationTitle(model.name)
    }

    private func preview(_ profile: HeadphoneProfile) -> DeviceState {
        var state = DeviceState()
        state.bands = profile.bands
        state.preamp = profile.preamp
        state.q = HeadphoneProfile.narrowQ
        return state
    }
}
