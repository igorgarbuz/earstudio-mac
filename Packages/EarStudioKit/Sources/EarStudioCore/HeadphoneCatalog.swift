import Foundation

public struct HeadphoneModel: Decodable, Identifiable {
    public var id: String { name }
    public let name: String
    public let profiles: [HeadphoneProfile]
}

public struct HeadphoneProfile: Decodable, Identifiable {
    public var id: String { source }
    public let source: String
    public let recommended: Bool
    public let preamp: Double
    public let bands: [Double]
    public static let narrowQ = 5791

    public var isRepresentable: Bool {
        bands.count == DeviceState.frequencies.count &&
            ([preamp] + bands).allSatisfy { $0.isFinite && (-12...12).contains($0) }
    }
}

public struct HeadphoneCatalog: Decodable {
    public let revision: String
    public let models: [HeadphoneModel]

    private let searchKeys: [(full: String, suffixes: [String])]

    private enum CodingKeys: CodingKey { case revision, models }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        revision = try values.decode(String.self, forKey: .revision)
        models = try values.decode([HeadphoneModel].self, forKey: .models)
        searchKeys = models.map { model in
            let words = Self.words(model.name)
            return (words.joined(), words.indices.dropFirst().map { words[$0...].joined() })
        }
    }

    private static func words(_ name: String) -> [Substring] {
        name.folding(options: [.diacriticInsensitive, .widthInsensitive], locale: nil)
            .lowercased().split { !$0.isLetter && !$0.isNumber }
    }

    public func search(_ query: String) -> [HeadphoneModel] {
        let words = Self.words(query)
        guard !words.isEmpty else { return models }
        let compact = words.joined()
        var exact: [HeadphoneModel] = []
        var modelNumbers: [HeadphoneModel] = []
        var partial: [HeadphoneModel] = []
        for (model, key) in zip(models, searchKeys) {
            if key.full == compact { exact.append(model) }
            else if key.suffixes.contains(compact) { modelNumbers.append(model) }
            else if words.allSatisfy({ key.full.contains($0) }) { partial.append(model) }
        }
        return exact + modelNumbers + partial
    }

    // Index once. The equalizer title is recomputed for every device state update.
    private static let namesByGains: [[UInt8]: Set<String>] = {
        guard case let .success(catalog) = bundled else { return [:] }
        var index: [[UInt8]: Set<String>] = [:]
        for model in catalog.models {
            for profile in model.profiles where profile.isRepresentable {
                let key = ([profile.preamp] + profile.bands).map(Wire.gain)
                index[key, default: []].insert(model.name)
            }
        }
        return index
    }()

    public static func matchingTitle(for state: DeviceState) -> String? {
        let gains = [state.preamp] + state.bands
        guard state.supportsQ, state.q == HeadphoneProfile.narrowQ, gains.count == 11,
              gains.allSatisfy({ $0.isFinite && (-12...12).contains($0) }),
              let names = namesByGains[gains.map(Wire.gain)] else { return nil }
        return names.count == 1 ? names.first : "Matching presets"
    }

    public static let bundled = Result {
        guard let url = Bundle.module.url(forResource: "HeadphoneCatalog", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}
