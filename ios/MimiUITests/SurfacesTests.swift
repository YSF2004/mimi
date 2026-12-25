import XCTest

/// The ways into Mimi from outside the app: the medium widget's Make my list button (and the
/// mimi://make-list link behind it), the Control Center control, and Siri. Drives the real Home
/// Screen, Control Center and Siri. Run with `ios/verify/shoot.sh uitest SurfacesTests`.
final class SurfacesTests: XCTestCase {
    private let app = XCUIApplication()
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let siri = XCUIApplication(bundleIdentifier: "com.apple.SiriViewService")
    /// From iOS 27 Siri is an app of its own, and draws its answers there.
    private let siriApp = XCUIApplication(bundleIdentifier: "com.apple.siri")
    private var itemsLeft: XCUIElement { app.progressIndicators["Items left"] }

    override func setUp() {
        continueAfterFailure = false
    }

    /// The link behind the widget's button, opened by the system the way a widget tap opens it.
    func testAMakeListLink() {
        launch(fresh: true)
        XCUIDevice.shared.press(.home)
        XCUIDevice.shared.system.open(URL(string: "mimi://make-list")!)
        let open = springboard.buttons["Open"]
        if open.waitForExistence(timeout: 2) { open.tap() }
        expectList("mimi://make-list")
    }

    /// "What's today's pick in Mimi": Siri answers with the dish and a card, without opening the app.
    func testBSiriTodaysPick() {
        launch(fresh: false)
        XCUIDevice.shared.press(.home)
        // Not the question echoed back: the answer names the price a serving.
        var answer: String?
        _ = askSiri("What's today's pick in Mimi") {
            answer = findLabel(matching: NSPredicate(format: "label CONTAINS[c] 'pick is' OR label CONTAINS[c] 'a serving'"), timeout: 15)
            return answer != nil
        }
        if answer == nil { dump("siri-pick") }
        XCTAssertNotNil(answer, "Siri didn't show today's pick")
        print("FLOW Siri today's pick: \(answer ?? "")")
        saveShot("siri-todays-pick")
        XCUIDevice.shared.press(.home)
    }

    /// Make my list on Siri's today's pick card: today's pick goes on the list without opening the app.
    /// (iOS 27 Siri answers a spoken "Make my list in Mimi" with "Sorry, I can't help with that", so the
    /// card's button is the way to make the list from Siri.) Skipped where Siri doesn't draw the card.
    func testCSiriMakeList() throws {
        launch(fresh: true)
        XCUIDevice.shared.press(.home)
        var shown: String?
        _ = askSiri("What's today's pick in Mimi") {
            shown = findLabel(matching: NSPredicate(format: "label CONTAINS[c] 'pick is' OR label CONTAINS[c] 'a serving'"), timeout: 15)
            return shown != nil
        }
        saveShot("siri-card")
        guard shown != nil else {
            dump("siri-card")
            return XCTFail("Siri didn't show today's pick")
        }
        // The simulator's Siri draws only the spoken answer, never Mimi's card; a device draws both.
        guard let button = siriCardButton("Make my list", timeout: 5) else {
            throw XCTSkip("Siri answered without drawing Mimi's card, so there's no Make my list button to tap")
        }
        button.tap()
        let changed = findLabel(matching: NSPredicate(format: "label CONTAINS[c] 'on your list'"), timeout: 6)
        print("FLOW Siri card Make my list: \(changed ?? "card unchanged"), Mimi \(app.state == .runningForeground ? "opened" : "stayed closed")")
        saveShot("siri-make-list")
        XCUIDevice.shared.press(.home)
        app.activate()
        app.tabBars.buttons["List"].tap()
        expectList("Siri card Make my list, then the List tab")
    }

    /// The Open my list control in Control Center, added once if it isn't there.
    func testDControlCenter() {
        launch(swap: "today")
        XCUIDevice.shared.press(.home)
        openControlCenter()
        var control = element(labelContains: "My list")
        if !control.waitForExistence(timeout: 2) {
            addControl()
            XCUIDevice.shared.press(.home)
            openControlCenter()
            control = element(labelContains: "My list")
        }
        if !control.waitForExistence(timeout: 4) { dump("cc-find") }
        XCTAssertTrue(control.exists, "No Mimi control in Control Center")
        saveShot("control-center")
        control.tap()
        expectList("Control Center")
    }

    /// The medium widget on the Home Screen, added once if it isn't there; its button makes the list.
    func testEWidgetButton() {
        launch(fresh: true)
        XCUIDevice.shared.press(.home)
        var button = element(labelContains: "Make my list")
        if !button.waitForExistence(timeout: 3) {
            addMediumWidget()
            button = element(labelContains: "Make my list")
        }
        if !button.waitForExistence(timeout: 8) { dump("widget-find") }
        XCTAssertTrue(button.exists, "No Make my list on the Home Screen")
        saveShot("widget-home")
        button.tap()
        expectList("widget button")
    }

    // MARK: - Steps

    private func launch(fresh: Bool = false, swap: String? = nil) {
        app.launchArguments = ["-mimiSkipOnboarding", "YES", "-mimiMute", "YES"]
        if fresh { app.launchArguments += ["-mimiFresh", "YES"] }
        if let swap { app.launchArguments += ["-mimiSwap", swap] }
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 8), "Mimi didn't open")
    }

    private func expectList(_ how: String) {
        let opened = itemsLeft.waitForExistence(timeout: 12)
        if !opened { dump("\(how)-app", in: app) }
        XCTAssertTrue(opened, "\(how): the list didn't open")
        print("FLOW \(how): list open, \(itemsLeft.value ?? "")")
        let notNow = app.buttons["Not now"]
        if notNow.waitForExistence(timeout: 2) { print("FLOW \(how): reminder offered"); notNow.tap() }
    }

    private func openControlCenter() {
        let start = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.003))
        start.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.6)))
        sleep(1)
    }

    private func addControl() {
        let addControl = springboard.buttons["Add a Control"]
        let edit = springboard.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'edit' OR label ==[c] 'add'")).firstMatch
        if edit.exists {
            edit.tap()
        } else {
            springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.93)).press(forDuration: 1.6)
        }
        if !addControl.waitForExistence(timeout: 4) { dump("cc-edit") }
        XCTAssertTrue(addControl.exists, "Control Center didn't enter editing")
        addControl.tap()
        let search = springboard.searchFields.firstMatch
        if !search.waitForExistence(timeout: 4) { dump("cc-gallery") }
        XCTAssertTrue(search.exists, "No search in the controls gallery")
        search.tap()
        search.typeText("Mimi")
        sleep(1)
        let tile = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] 'open my list' AND elementType != %d", XCUIElement.ElementType.searchField.rawValue))
            .firstMatch
        if !tile.waitForExistence(timeout: 4) { dump("cc-search") }
        XCTAssertTrue(tile.exists, "Mimi's control isn't in the gallery")
        tile.tap()
        sleep(1)
        dump("cc-added")
    }

    private func addMediumWidget() {
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 1.6)
        let editHome = springboard.buttons["Edit Home Screen"]
        if editHome.waitForExistence(timeout: 1) { editHome.tap() }
        let edit = springboard.buttons["Edit"]
        if !edit.waitForExistence(timeout: 4) { dump("home-edit") }
        XCTAssertTrue(edit.exists, "Home Screen didn't enter editing")
        edit.tap()
        let addWidget = springboard.buttons["Add Widget"]
        if !addWidget.waitForExistence(timeout: 3) { dump("home-edit-menu") }
        XCTAssertTrue(addWidget.exists, "No Add Widget")
        addWidget.tap()
        // The gallery's own search field, not the one on the Today view off screen.
        sleep(2)
        let width = springboard.frame.width
        let onScreen = { (field: XCUIElement) in field.frame.minX >= 0 && field.frame.minX < width }
        guard let search = (springboard.searchFields.allElementsBoundByIndex + springboard.textFields.allElementsBoundByIndex).first(where: onScreen) else {
            dump("widget-gallery"); XCTFail("No search in the widget gallery"); return
        }
        search.tap()
        sleep(1)
        springboard.typeText("Mimi")
        sleep(1)
        let mimi = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label ==[c] 'Mimi' AND elementType != %d", XCUIElement.ElementType.searchField.rawValue))
            .firstMatch
        if !mimi.waitForExistence(timeout: 4) { dump("widget-search") }
        XCTAssertTrue(mimi.exists, "Mimi isn't in the widget gallery")
        mimi.tap()
        sleep(1)
        dump("widget-sizes")
        // Page through the sizes to Today's pick, medium: the one with the Make my list button.
        let medium = springboard.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'pick' AND value CONTAINS[c] 'Medium'")).firstMatch
        for _ in 0..<4 {
            if medium.exists && medium.frame.minX >= 0 && medium.frame.maxX <= width { break }
            springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.6))
                .press(forDuration: 0.05, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.6)))
            sleep(1)
        }
        print("FLOW widget gallery on: \(medium.exists ? medium.label + " · " + String(describing: medium.value ?? "") : "no medium")")
        let add = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 3), "No Add Widget button")
        add.tap()
        let done = springboard.buttons["Done"]
        if done.waitForExistence(timeout: 3) { done.tap() }
        sleep(2)
        saveShot("widget-added")
    }

    // MARK: - Helpers

    /// Asks Siri, accepting the one-time "Turn on mimi shortcuts with Siri?" card, and asks again
    /// once if the first try was spent on that card.
    private func askSiri(_ text: String, until done: () -> Bool) -> Bool {
        for attempt in 1...2 {
            XCUIDevice.shared.siriService.activate(voiceRecognitionText: text)
            let turnOn = springboard.buttons["Turn On"]
            if turnOn.waitForExistence(timeout: 4) {
                print("FLOW Siri asked to turn on mimi shortcuts (try \(attempt))")
                turnOn.tap()
            }
            if done() { return true }
        }
        return false
    }

    /// A button on Siri's card, not the Home Screen widget's own Make my list button.
    private func siriCardButton(_ label: String, timeout: TimeInterval) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            for root in siriRoots {
                let named = NSPredicate(format: "label == %@", label)
                let button = root.buttons.matching(named).firstMatch
                if button.exists { return button }
                let any = root.descendants(matching: .any).matching(named).firstMatch
                if any.exists { print("FLOW Siri card's \(label) is a \(any.elementType.rawValue), not a button"); return any }
            }
            sleep(1)
        } while Date() < deadline
        return nil
    }

    private func element(labelContains text: String) -> XCUIElement {
        springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    /// Where Siri draws its answer: its window on SpringBoard, its view service, or (iOS 27) the Siri
    /// app. Never the whole of SpringBoard: the Home Screen widget shows the same "$2.40 a serving" line.
    private var siriRoots: [XCUIElement] {
        [springboard.windows.matching(identifier: "siri-interface-window").firstMatch]
            + ([siri, siriApp].filter { $0.state != .notRunning } as [XCUIElement])
    }

    private func findLabel(matching predicate: NSPredicate, timeout: TimeInterval) -> String? {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            for root in siriRoots {
                let match = root.descendants(matching: .any).matching(predicate).firstMatch
                if match.exists { return match.label }
            }
            sleep(1)
        } while Date() < deadline
        return nil
    }

    /// Prints what's on screen, so a step that can't find its button shows what is there.
    private func dump(_ tag: String, in host: XCUIApplication? = nil) {
        let hosts = host.map { [$0] } ?? [springboard, siri, siriApp].filter { $0.state != .notRunning }
        for host in hosts {
            let lines = host.debugDescription.split(separator: "\n").filter { $0.contains("label:") || $0.contains("identifier:") }
            for line in lines.prefix(70) { print("DUMP \(tag) \(line.trimmingCharacters(in: .whitespaces))") }
        }
        saveShot("debug-\(tag)")
    }

    /// Saved next to shoot.sh's screenshots (ios/verify/shots/<name>.png) for design review.
    private func saveShot(_ name: String) {
        let shots = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("verify/shots")
        guard FileManager.default.fileExists(atPath: shots.path) else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: shots.appendingPathComponent("\(name).png"))
    }
}
