import XCTest

/// Run on a compact iPhone and a larger iPhone. Screenshots are retained in the
/// test result bundle for visual review; no Bluetooth hardware is required.
@MainActor
final class IPhoneLayoutTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    override func tearDownWithError() throws {
        app.terminate()
        XCUIDevice.shared.orientation = .portrait
    }

    private func openPresetsWithEQOff() {
        launch(demo: true, tab: "equalizer")
        let enabled = app.switches["eq.enabled"]
        XCTAssertTrue(enabled.waitForExistence(timeout: 5))
        enabled.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertEqual(enabled.value as? String, "0")
        app.buttons["eq.presets"].tap()
    }

    func testBandWidthPickerShowsQValues() {
        launch(demo: true, tab: "equalizer")
        let width = app.buttons["eq.bandWidth"]
        reveal(width)
        width.tap()
        let wide = app.buttons["Wide · Q 0.71"]
        capture("band-width-options")
        XCTAssertTrue(wide.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Narrow · Q 1.41"].exists)
        wide.tap()
        capture("band-width-wide")
        XCTAssertTrue(width.label.contains("Wide · Q 0.71"), width.label)
    }

    func testSingleMeasurementShowsReadOnlySource() {
        launch(demo: true, tab: "equalizer")
        app.buttons["eq.presets"].tap()
        app.buttons["Headphone presets"].tap()
        app.buttons["1Custom SA02"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["1Custom SA02"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Source"].exists)
        XCTAssertFalse(app.staticTexts["Recommended by AutoEq"].exists)
        capture("single-measurement")
        let width = app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS %@ AND (label CONTAINS %@ OR value == %@)",
            "Band width", "Narrow · Q 1.41", "Narrow · Q 1.41"
        )).firstMatch
        XCTAssertTrue(width.exists)
    }

    func testSearchAndApplyHeadphonePreset() {
        openPresetsWithEQOff()
        let browse = app.buttons["Headphone presets"]
        reveal(browse)
        browse.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        XCTAssertTrue(search.isHittable)
        XCTAssertLessThan(search.frame.midY, app.frame.midY)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        XCTAssertTrue(app.tabBars.buttons["Settings"].isHittable)
        search.tap()
        search.typeText("hd650")
        app.buttons["Sennheiser HD 650"].firstMatch.tap()
        let source = app.buttons["Source"]
        let recommended = "oratory1990/over-ear"
        XCTAssertEqual(source.value as? String, recommended)
        XCTAssertFalse(app.staticTexts["Recommended by AutoEq"].exists)
        capture("multiple-measurements")
        source.tap()
        let markedSource = app.buttons.matching(NSPredicate(
            format: "label CONTAINS %@ AND label CONTAINS %@", recommended, "Recommended by AutoEq"
        )).firstMatch
        capture("headphone-sources")
        XCTAssertTrue(markedSource.waitForExistence(timeout: 5))
        let alternate = "Innerfidelity/over-ear"
        let measurement = app.buttons[alternate]
        reveal(measurement)
        measurement.tap()
        XCTAssertEqual(source.value as? String, alternate)
        let apply = app.navigationBars.buttons["Apply"]
        let notice = app.staticTexts["Applying this preset will enable the equalizer."]
        XCTAssertTrue(notice.exists)
        XCTAssertTrue(apply.isEnabled)
        apply.tap()
        XCTAssertTrue(app.staticTexts["Matches current settings"].waitForExistence(timeout: 5))
        XCTAssertFalse(apply.isEnabled)
        XCTAssertFalse(notice.exists)
        capture("headphone-preset-applied")
        navigateBack(from: "Sennheiser HD 650", to: "Headphone presets")
        // Restored search can replace Back with Close or Cancel depending on iOS.
        let closeSearch = app.buttons.matching(NSPredicate(
            format: "label IN %@", ["Close", "Cancel"]
        )).firstMatch
        if closeSearch.waitForExistence(timeout: 5) { closeSearch.tap() }
        navigateBack(from: "Headphone presets", to: "Presets")
        XCTAssertTrue(browse.waitForExistence(timeout: 5))
        browse.tap()
        let recent = app.buttons["presets.recent.Sennheiser HD 650.\(alternate)"]
        XCTAssertTrue(recent.waitForExistence(timeout: 5))
        XCTAssertTrue(search.isHittable)
        capture("headphone-presets")
        recent.tap()
        XCTAssertEqual(source.value as? String, alternate)
        XCTAssertTrue(app.staticTexts["Matches current settings"].exists)
    }

    func testPresetSelectionMovesBetweenRows() {
        openPresetsWithEQOff()
        app.buttons["Sound presets"].tap()
        let notice = app.staticTexts["Selecting a preset will enable the equalizer."]
        XCTAssertTrue(notice.waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["Settings"].isHittable)
        capture("sound-presets-eq-off")
        let acoustic = app.buttons["presets.factory.0"]
        let bass = app.buttons["presets.factory.1"]
        reveal(acoustic)
        acoustic.tap()
        XCTAssertFalse(notice.exists)
        XCTAssertEqual(acoustic.value as? String, "Selected")
        reveal(bass)
        bass.tap()
        XCTAssertEqual(bass.value as? String, "Selected")
        XCTAssertNotEqual(acoustic.value as? String, "Selected")
        capture("preset-selection")
    }

    func testRememberedDeviceActionsShareStatusRow() {
        launch(rememberedDevice: true)
        let status = app.staticTexts["Not connected"]
        let connect = app.buttons["device.connect"]
        let change = app.buttons["device.change"]
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        capture("device-remembered-default")
        XCTAssertEqual(connect.frame.midY, status.frame.midY, accuracy: 1)
        XCTAssertLessThan(status.frame.maxX, connect.frame.minX)
        XCTAssertEqual(change.label, "Change device")
        let font = UIFont.preferredFont(forTextStyle: .subheadline)
        XCTAssertGreaterThanOrEqual(connect.frame.width, floor(("Connect" as NSString).size(withAttributes: [.font: font]).width))
        XCTAssertLessThan(change.frame.width, ("Change device" as NSString).size(withAttributes: [.font: font]).width)
        XCTAssertEqual(connect.frame.midY, change.frame.midY, accuracy: 1)
        XCTAssertLessThan(connect.frame.maxX, change.frame.minX)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "iPhone Control Center")).firstMatch.exists)
    }

    func testRememberedDeviceConnectionActionsFit() {
        let size = UIContentSizeCategory.extraExtraExtraLarge
        launch(textSize: size, rememberedDevice: true)
        let font = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: UITraitCollection(preferredContentSizeCategory: size))
        let connect = app.buttons["device.connect"]
        let change = app.buttons["device.change"]
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        capture("device-remembered")
        XCTAssertGreaterThanOrEqual(connect.frame.minY, app.staticTexts["Not connected"].frame.maxY)
        XCTAssertEqual(connect.frame.minX, app.staticTexts["EarStudio"].frame.minX, accuracy: 1)
        for button in [connect, change] {
            XCTAssertTrue(button.isHittable)
            let width = (button.label as NSString).size(withAttributes: [.font: font]).width
            XCTAssertGreaterThanOrEqual(button.frame.width, floor(width), "Keep the whole label on one line.")
        }
    }

    func testDisconnectedControlsRequireConnection() {
        launch()
        XCTAssertFalse(app.buttons["device.demo"].exists)
        XCTAssertFalse(app.buttons["demo.exit"].exists)
        XCTAssertFalse(app.staticTexts["Explore without a device"].exists)
        XCTAssertEqual(app.alerts.count, 0, "Launching must not show a device authorization prompt.")
        XCTAssertEqual(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.count, 0,
                       "Launching must not request Bluetooth permission before the user chooses Find EarStudio.")
        let status = app.staticTexts["Not connected"]
        XCTAssertTrue(status.exists)
        let card = app.collectionViews.cells.firstMatch
        XCTAssertTrue(card.exists)
        XCTAssertLessThan(card.frame.height, 360, "Disconnected card must stay content-sized.")
        XCTAssertLessThan(status.frame.maxY, card.frame.maxY)
        let connect = app.buttons["device.connect"]
        XCTAssertTrue(connect.isHittable)
        XCTAssertGreaterThanOrEqual(connect.frame.minY, card.frame.minY)
        XCTAssertLessThanOrEqual(connect.frame.maxY, card.frame.maxY,
                                 "Connection actions belong inside the device card.")
        capture("device-disconnected-portrait")

        tab("Equalizer")
        let enabled = app.switches["eq.enabled"]
        XCTAssertTrue(enabled.waitForExistence(timeout: 5))
        XCTAssertFalse(enabled.isEnabled)
        capture("equalizer-disconnected-portrait")

    }

    func testDebugDemoLaunchEnablesControlsWithoutPublicDemoUI() {
        launch(demo: true, tab: "equalizer")
        let enabled = app.switches["eq.enabled"]
        XCTAssertTrue(enabled.waitForExistence(timeout: 5))
        XCTAssertTrue(enabled.isEnabled)
        XCTAssertFalse(app.buttons["demo.exit"].exists)
        tab("Device")
        XCTAssertFalse(app.buttons["device.demo"].exists)
        XCTAssertTrue(app.buttons["device.connect"].exists)
        let card = app.collectionViews.cells.firstMatch
        XCTAssertLessThan(card.frame.height, 360, "Battery status must not stretch the device card.")
        XCTAssertTrue(app.staticTexts["Demo mode"].exists)
        let battery = app.descendants(matching: .any).matching(identifier: "device.battery").firstMatch
        XCTAssertTrue(battery.exists)
        XCTAssertEqual(battery.value as? String, "82 percent")
        capture("device-demo-battery")
    }

    func testAllTenBandsAreReachableAndPresetCanBeSaved() {
        launch(demo: true, tab: "equalizer")
        XCTAssertTrue(app.switches["eq.enabled"].waitForExistence(timeout: 5))
        capture("equalizer-demo-portrait")

        for index in 0..<10 {
            let band = app.sliders["eq.band.\(index)"]
            reveal(band)
            assertControlFits(band)
            let curve = app.descendants(matching: .any).matching(identifier: "eq.curve").firstMatch
            XCTAssertTrue(curve.exists)
            XCTAssertGreaterThanOrEqual(curve.frame.minY, app.navigationBars.firstMatch.frame.maxY - 1)
            XCTAssertLessThanOrEqual(curve.frame.maxY, band.frame.minY,
                                     "The curve must stay visible above the band being adjusted.")
            if index == 0 {
                band.adjust(toNormalizedSliderPosition: 0.65)
                capture("equalizer-first-band-portrait")
            } else if index == 9 {
                band.adjust(toNormalizedSliderPosition: 0.40)
                capture("equalizer-last-band-portrait")
            }
        }

        let presets = app.buttons["eq.presets"]
        reveal(presets, direction: .down)
        presets.tap()
        let save = app.buttons["presets.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()
        let alert = app.alerts["Save preset"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        let name = alert.textFields.firstMatch
        name.tap()
        if let existing = name.value as? String, existing != "Preset name" {
            name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
        }
        name.typeText("Phone layout test")
        // SwiftUI alerts expose a container and nested button with the same ID.
        alert.buttons.matching(identifier: "presets.confirm").firstMatch.tap()
        let saved = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Phone layout test")).firstMatch
        reveal(saved)
        XCTAssertTrue(saved.isHittable)
        capture("presets-saved-portrait")
    }

    func testLandscapeKeepsTabsAndSettingsReachable() {
        launch(demo: true, tab: "equalizer")
        XCTAssertTrue(app.switches["eq.enabled"].waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .landscapeLeft
        let first = app.sliders["eq.band.0"]
        reveal(first)
        assertControlFits(first)
        capture("equalizer-demo-landscape")
        tab("Settings")
        let sound = app.buttons["settings.sound"]
        reveal(sound)
        sound.tap()
        let crossfeed = app.sliders["slider.Crossfeed"]
        reveal(crossfeed)
        assertControlFits(crossfeed)
        capture("sound-settings-landscape")
    }

    func testLargestAccessibilityTextStillAllowsBandAndSettingsNavigation() {
        launch(demo: true, tab: "equalizer", textSize: .accessibilityExtraExtraExtraLarge)
        XCTAssertTrue(app.switches["eq.enabled"].waitForExistence(timeout: 5))
        capture("equalizer-accessibility-text-top")
        let first = app.sliders["eq.band.0"]
        reveal(first)
        assertControlFits(first)
        capture("equalizer-accessibility-text-band")
        let last = app.sliders["eq.band.9"]
        reveal(last)
        assertControlFits(last)
        capture("equalizer-accessibility-text-last-band")
        tab("Settings")
        let sound = app.buttons["settings.sound"]
        reveal(sound)
        assertControlFits(sound)
        capture("settings-accessibility-text")
        sound.tap()
        let crossfeed = app.sliders["slider.Crossfeed"]
        reveal(crossfeed)
        assertControlFits(crossfeed)
        capture("sound-accessibility-text")
        tab("Device")
        let connect = app.buttons["device.connect"]
        reveal(connect, direction: .down)
        assertControlFits(connect)
        capture("device-accessibility-text")
    }

    private func navigateBack(from title: String, to previousTitle: String) {
        // Some runtimes expose only the previous screen's title, without an identifier.
        let back = app.navigationBars[title].buttons.matching(NSPredicate(
            format: "identifier == 'BackButton' OR label == %@ OR label == 'Back'", previousTitle
        )).firstMatch
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 5))
        back.tap()
        XCTAssertTrue(app.navigationBars[previousTitle].waitForExistence(timeout: 5))
    }

    private func launch(demo: Bool = false, tab: String = "device",
                        textSize: UIContentSizeCategory? = nil, rememberedDevice: Bool = false) {
        app.launchArguments = ["--ui-testing", "--screenshot-tab=\(tab)"]
        if demo { app.launchArguments.append("--demo") }
        if rememberedDevice { app.launchArguments.append("--remembered-device") }
        if let textSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", textSize.rawValue]
        }
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Device"].waitForExistence(timeout: 10))
    }

    private func tab(_ label: String) {
        let button = app.tabBars.buttons[label]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        XCTAssertTrue(button.isHittable, "The \(label) tab must stay reachable.")
        button.tap()
    }

    private enum ScrollDirection { case up, down }

    private func reveal(_ element: XCUIElement, direction: ScrollDirection = .up,
                        file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<40 {
            let list = app.collectionViews.firstMatch
            let scroll = list.exists ? list : app.scrollViews.firstMatch
            let surface = scroll.exists ? scroll : app!
            var viewport = surface.frame.intersection(app.frame)
            let navigation = app.navigationBars.firstMatch
            let tabs = app.tabBars.firstMatch
            var top = navigation.exists ? max(viewport.minY, navigation.frame.maxY) : viewport.minY
            let curve = app.descendants(matching: .any).matching(identifier: "eq.curve").firstMatch
            if element.exists && element.elementType == .slider && curve.exists && curve.frame.minY <= top + 1 {
                top = max(top, curve.frame.maxY)
            }
            let bottom = tabs.exists ? min(viewport.maxY, tabs.frame.minY) : viewport.maxY
            viewport = CGRect(x: viewport.minX, y: top + 6,
                              width: viewport.width, height: max(1, bottom - top - 12))

            var nextDirection = direction
            if element.exists {
                let frame = element.frame
                if element.isHittable && frame.minY >= viewport.minY && frame.maxY <= viewport.maxY { return }
                // A large flick can jump past the target, especially in landscape.
                // Correct direction from the target's geometry rather than continuing
                // toward the end of the list forever.
                if frame.width > 0 && frame.height > 0 {
                    if frame.minY < viewport.minY { nextDirection = .down }
                    else if frame.maxY > viewport.maxY { nextDirection = .up }
                }
            }
            // A native slider can consume a vertical swipe started on its thumb.
            // Drag from the List's leading gutter with a modest distance and no
            // momentum, keeping the gesture clear of navigation and the tab bar.
            // Landscape on a notched phone adds a side safe area. Derive the
            // gutter from an actual row, since the collection spans that margin.
            let cell = list.cells.firstMatch
            let leading = list.exists && cell.exists ? cell.frame.minX : viewport.minX
            let x = min(viewport.maxX - 8, max(viewport.minX, leading) + 8)
            let low = viewport.minY + viewport.height * 0.72
            let high = viewport.minY + viewport.height * 0.28
            let origin = app.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: x - app.frame.minX,
                                                   dy: (nextDirection == .up ? low : high) - app.frame.minY))
            let finish = origin.withOffset(CGVector(dx: x - app.frame.minX,
                                                    dy: (nextDirection == .up ? high : low) - app.frame.minY))
            start.press(forDuration: 0.05, thenDragTo: finish, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        capture("unreachable-\(element.identifier)")
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Hierarchy for unreachable \(element.identifier)"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        XCTFail("Control was not reachable by scrolling: \(element)", file: file, line: line)
    }

    private func assertControlFits(_ element: XCUIElement,
                                   file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.isHittable, file: file, line: line)
        let frame = element.frame
        let screen = app.frame
        // UIKit reports the native UISlider's 31-point accessibility frame even
        // when SwiftUI allocates a 44-point touch area. Check its identified
        // layout row rather than mistaking the thumb's frame for the layout.
        let layoutElement: XCUIElement
        if element.elementType == .slider {
            let rowID = "row.\(element.identifier)"
            let other = app.otherElements[rowID]
            layoutElement = other.exists ? other : app.descendants(matching: .any).matching(identifier: rowID).firstMatch
        } else {
            layoutElement = element
        }
        XCTAssertTrue(layoutElement.exists, "The control needs an identifiable layout container.", file: file, line: line)
        XCTAssertGreaterThanOrEqual(layoutElement.frame.height, 44,
                                   "Control layout must reserve at least 44 points vertically.", file: file, line: line)
        XCTAssertGreaterThanOrEqual(layoutElement.frame.minX, screen.minX, file: file, line: line)
        XCTAssertLessThanOrEqual(layoutElement.frame.maxX, screen.maxX,
                                 "The control's labels or layout row extend beyond the screen.", file: file, line: line)
        XCTAssertGreaterThan(frame.width, 44, file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.minX, screen.minX, file: file, line: line)
        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX, "Control extends beyond the iPhone screen.", file: file, line: line)
    }

    private func capture(_ name: String) {
        // Whole-screen capture avoids XCUIApplication's stale portrait crop
        // after rotation on recent iOS Simulator runtimes.
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
