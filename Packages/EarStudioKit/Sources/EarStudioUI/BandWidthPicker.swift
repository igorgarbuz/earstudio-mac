import SwiftUI

enum EQBandWidth: Int, CaseIterable {
    case wide = 2896
    case narrow = 5791

    var label: String {
        switch self {
        case .wide: return "Wide · Q 0.71"
        case .narrow: return "Narrow · Q 1.41"
        }
    }
}

public struct BandWidthPicker: View {
    @Binding private var selection: Int

    public init(selection: Binding<Int>) {
        _selection = selection
    }

    public var body: some View {
        Picker("Band width", selection: $selection) {
            ForEach(EQBandWidth.allCases, id: \.rawValue) { width in
                Text(width.label).tag(width.rawValue)
            }
        }
    }
}
