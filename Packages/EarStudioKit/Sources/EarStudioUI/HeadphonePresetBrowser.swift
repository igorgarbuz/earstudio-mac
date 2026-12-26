import SwiftUI
import EarStudioCore
import EarStudioSession

public struct HeadphonePresetBrowser: View {
    @ObservedObject private var session: DeviceSession
    #if os(macOS)
    @Environment(\.dismiss) private var dismiss
    @FocusState private var searching: Bool
    #endif
    @State private var query = ""

    public init(session: DeviceSession) { self.session = session }

    public var body: some View {
        #if os(macOS)
        NavigationStack {
            PresetSheet(title: "Headphone presets") {
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            } content: {
                HStack {
                    Button { searching = true } label: {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Search headphones")
                    .keyboardShortcut("f", modifiers: .command)
                    TextField("Search by brand or model", text: $query)
                        .textFieldStyle(.plain)
                        .focused($searching)
                    if !query.isEmpty {
                        Button {
                            query = ""
                            searching = true
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(8)
                .background(StudioTheme.card, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(searching ? StudioTheme.green : StudioTheme.border))
                catalogView
            }
        }
        .onExitCommand { dismiss() }
        #else
        catalogView
        #endif
    }

    private var catalogView: some View {
        Group {
            switch HeadphoneCatalog.bundled {
            case .success(let catalog):
                let matches = catalog.search(query)
                #if os(macOS)
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        catalogRows(catalog, matches: matches)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
                .id(query)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(StudioTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay { if matches.isEmpty { ContentUnavailableView.search(text: query) } }
                #else
                List { catalogRows(catalog, matches: matches) }
                    .overlay { if matches.isEmpty { ContentUnavailableView.search(text: query) } }
                    .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                                prompt: "Search by brand or model")
                #endif
            case .failure:
                ContentUnavailableView("Couldn’t load headphone presets", systemImage: "headphones")
            }
        }
        #if os(iOS)
        .navigationTitle("Headphone presets")
        #endif
    }

    @ViewBuilder private func catalogRows(_ catalog: HeadphoneCatalog, matches: [HeadphoneModel]) -> some View {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let recent = session.recentHeadphones.compactMap { entry -> (model: HeadphoneModel, entry: RecentHeadphonePreset)? in
                guard let model = catalog.models.first(where: { $0.name == entry.modelName }),
                      model.profiles.contains(where: { $0.source == entry.source }) else { return nil }
                return (model, entry)
            }
            if !recent.isEmpty {
                Section {
                    ForEach(recent, id: \.entry) { item in
                        modelLink(item.model, source: item.entry.source)
                            .accessibilityIdentifier("presets.recent.\(item.model.name).\(item.entry.source)")
                    }
                } header: { heading("Recently used") }
            }
        }
        if !matches.isEmpty {
            Section {
                ForEach(matches) { model in
                    modelLink(model)
                }
            } header: { heading("Headphones") }
        }
    }

    private func heading(_ title: LocalizedStringKey) -> some View {
        Text(title)
            #if os(macOS)
            .font(.callout.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.top, 14)
            .padding(.bottom, 5)
            #endif
    }

    private func modelLink(_ model: HeadphoneModel, source: String? = nil) -> some View {
        NavigationLink {
            HeadphoneDetail(model: model, session: session, source: source)
        } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text(model.name)
                    if let source { Text(source).font(.caption).foregroundStyle(.secondary) }
                }
                #if os(macOS)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                #endif
            }
            #if os(macOS)
            .padding(.vertical, 8)
            .overlay(alignment: .bottom) { StudioTheme.border.frame(height: 1) }
            #endif
            .contentShape(Rectangle())
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #endif
    }
}

private struct HeadphoneDetail: View {
    let model: HeadphoneModel
    @ObservedObject var session: DeviceSession
    @State private var selection = 0
    #if os(macOS)
    @Environment(\.dismiss) private var back
    #endif

    init(model: HeadphoneModel, session: DeviceSession, source: String? = nil) {
        self.model = model
        self.session = session
        _selection = State(initialValue: model.profiles.firstIndex { $0.source == source } ?? 0)
    }

    var body: some View {
        let profile = model.profiles[selection]
        let correction = preview(profile)
        let matches = session.matchesHeadphoneProfile(profile)
        let canApply = session.canApplyHeadphoneProfile && session.pendingCount == 0 &&
            (!session.state.eqEnabled || !matches)
        #if os(macOS)
        PresetSheet(title: model.name, back: back.callAsFunction) {
            applyButton(profile, enabled: canApply)
                .buttonStyle(.borderedProminent)
        } content: {
            details(profile, correction: correction, matches: matches)
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .background(StudioTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        #else
        details(profile, correction: correction, matches: matches)
            .navigationTitle(model.name)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    applyButton(profile, enabled: canApply)
                }
            }
        #endif
    }

    private func applyButton(_ profile: HeadphoneProfile, enabled: Bool) -> some View {
        Button("Apply") { session.applyHeadphoneProfile(profile, for: model) }
            .disabled(!enabled)
    }

    private func details(_ profile: HeadphoneProfile, correction: DeviceState, matches: Bool) -> some View {
        List {
            Section("Measurement") {
                if model.profiles.count == 1 {
                    LabeledContent("Source", value: profile.source)
                } else {
                    #if os(macOS)
                    LabeledContent("Source") {
                        Menu(profile.source) {
                            Picker("Source", selection: $selection) {
                                ForEach(Array(model.profiles.enumerated()), id: \.element.id) { index, item in
                                    Text(item.source + (item.recommended ? " · Recommended by AutoEq" : ""))
                                        .tag(index)
                                        .accessibilityIdentifier("presets.measurement.\(item.source)")
                                }
                            }
                            .pickerStyle(.inline)
                            .labelsHidden()
                        }
                        .fixedSize()
                    }
                    #else
                    NavigationLink {
                        MeasurementPicker(model: model, selection: $selection)
                    } label: {
                        LabeledContent("Source", value: profile.source)
                    }
                    .accessibilityLabel("Source")
                    .accessibilityValue(profile.source)
                    #endif
                }
            }
            Section {
                EQChart(state: correction, active: true)
                    .frame(height: 130)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: 8))
                LabeledContent("Preamp", value: "\(profile.preamp.formatted()) dB")
                if let width = EQBandWidth(rawValue: correction.q) {
                    LabeledContent("Band width", value: width.label)
                }
            } header: {
                Text("Estimated correction")
            } footer: {
                #if os(iOS)
                status(matches: matches)
                #endif
            }
            #if os(macOS)
            status(matches: matches)
                .padding(.vertical, 8)
                .listRowSeparator(.hidden)
            #endif
        }
    }

    private func status(matches: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if session.canEdit && matches {
                matchLabel.foregroundStyle(StudioTheme.green)
            }
            if let message = session.message { Text(message) }
            applicationNotes
            Text("Presets by AutoEq · Jaakko Pasanen").padding(.top, 6)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }

    private var matchLabel: some View {
        Label(session.state.supportsQ ? "Matches current settings" : "Band gains and preamp match", systemImage: "checkmark")
    }

    @ViewBuilder private var applicationNotes: some View {
        if !session.canEdit {
            Text("Connect your ES100 to apply this preset.")
        } else {
            if !session.state.supportsQ {
                Text("This firmware can apply the gains and preamp. Its band width cannot be verified.")
            }
            if !session.state.eqEnabled {
                Text("Applying this preset will enable the equalizer.")
            }
        }
    }

    private func preview(_ profile: HeadphoneProfile) -> DeviceState {
        var state = DeviceState()
        state.bands = profile.bands
        state.preamp = profile.preamp
        state.q = HeadphoneProfile.narrowQ
        return state
    }
}

#if os(iOS)
private struct MeasurementPicker: View {
    let model: HeadphoneModel
    @Binding var selection: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Picker("Source", selection: $selection) {
                ForEach(Array(model.profiles.enumerated()), id: \.element.id) { index, item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.source)
                        if item.recommended {
                            Text("Recommended by AutoEq").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .tag(index)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
        .navigationTitle("Source")
        .onChange(of: selection) { dismiss() }
    }
}
#endif
