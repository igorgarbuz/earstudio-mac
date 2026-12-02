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
                    let matches = catalog.search(query)
                    List {
                        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            let recent = session.recentHeadphones.compactMap { entry -> (model: HeadphoneModel, entry: RecentHeadphonePreset)? in
                                guard let model = catalog.models.first(where: { $0.name == entry.modelName }),
                                      model.profiles.contains(where: { $0.source == entry.source }) else { return nil }
                                return (model, entry)
                            }
                            if !recent.isEmpty {
                                Section("Recently used") {
                                    ForEach(recent, id: \.entry) { item in
                                        NavigationLink {
                                            detail(item.model, source: item.entry.source)
                                        } label: {
                                            VStack(alignment: .leading) {
                                                Text(item.model.name)
                                                Text(item.entry.source).font(.caption).foregroundStyle(.secondary)
                                            }
                                        }
                                        .accessibilityIdentifier("presets.recent.\(item.model.name).\(item.entry.source)")
                                    }
                                }
                            }
                        }
                        Section("Headphones") {
                            ForEach(matches) { model in
                                NavigationLink(model.name) {
                                    detail(model)
                                }
                            }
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

    private func detail(_ model: HeadphoneModel, source: String? = nil) -> some View {
        HeadphoneDetail(model: model, session: session, source: source)
            .toolbar { Button("Done") { dismiss() } }
    }
}

private struct HeadphoneDetail: View {
    let model: HeadphoneModel
    @ObservedObject var session: DeviceSession
    @State private var selection = 0
    @State private var showingMeasurements = false

    init(model: HeadphoneModel, session: DeviceSession, source: String? = nil) {
        self.model = model
        self.session = session
        _selection = State(initialValue: model.profiles.firstIndex { $0.source == source } ?? 0)
    }

    var body: some View {
        let profile = model.profiles[selection]
        List {
            Section("Measurement") {
                Text(profile.source)
                if profile.recommended { Text("Recommended by AutoEq").font(.caption).foregroundStyle(.secondary) }
                if model.profiles.count > 1 {
                    DisclosureGroup("Other measurements", isExpanded: $showingMeasurements) {
                        ForEach(Array(model.profiles.enumerated()), id: \.element.id) { index, item in
                            Button {
                                selection = index
                                showingMeasurements = false
                            } label: {
                                HStack {
                                    Text(item.source + (item.recommended ? " · Recommended" : ""))
                                    Spacer()
                                    if selection == index { Image(systemName: "checkmark") }
                                }
                            }.accessibilityIdentifier("presets.measurement.\(item.source)")
                        }
                    }
                }
            }
            Section("Estimated correction") {
                EQChart(state: preview(profile), active: true)
                    .frame(height: 130)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: 8))
                LabeledContent("Preamp", value: "\(profile.preamp.formatted()) dB")
            }
            Section {
                Button("Apply preset") { session.applyHeadphoneProfile(profile, for: model) }
                    .buttonStyle(.borderedProminent)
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
