import XCTest

/// Not a real test: taps through the app like a user so the simulator can be screen-recorded.
/// Driven by video-kit/record_walkthroughs.py.
final class DemoWalkthrough: XCTestCase {
    let app = XCUIApplication()
    let page = 1.5  // seconds to linger on each page

    func pause(_ s: Double) { Thread.sleep(forTimeInterval: s) }
    func mark(_ s: String) {
        try? "\(s) \(Date().timeIntervalSince1970)\n".appendLine(to: "/private/tmp/claude-501/demo_marks.txt")
    }

    /// Taps the first hittable button whose label starts with `prefix`; logs and carries on if absent.
    @discardableResult func btn(_ prefix: String, wait: Double = 3, after: Double? = nil) -> Bool {
        let q = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", prefix))
        let end = Date().addingTimeInterval(wait)
        repeat {
            if let e = q.allElementsBoundByIndex.first(where: { $0.exists && $0.isHittable }) {
                print("DEMO-TAP: \(e.label.prefix(50))"); e.tap(); pause(after ?? page); return true
            }
            pause(0.3)
        } while Date() < end
        print("DEMO-MISSING: \(prefix) | buttons: \(app.buttons.allElementsBoundByIndex.prefix(12).map(\.label))"); return false
    }
    func tab(_ name: String) { let b = app.tabBars.buttons[name]; if b.waitForExistence(timeout: 3) { b.tap() }; pause(page) }
    func scroll(up: Bool = true) {
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.75 : 0.3))
            .press(forDuration: 0.1, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.3 : 0.75)))
        pause(1)
    }
    func sw(_ n: String) { let s = app.switches[n]; if s.waitForExistence(timeout: 2) { s.tap() }; pause(1) }
    func back() { let b = app.navigationBars.buttons.firstMatch; if b.waitForExistence(timeout: 2) { b.tap() }; pause(1) }
    func start() { continueAfterFailure = true; app.launchArguments += ["-onboarded", "NO"]; app.launch(); pause(page); mark("start") }

    func testFamilies() {
        start()
        btn("Continue with Singpass")                       // Welcome -> family profile
        btn("7–9", after: 1); btn("Music", after: 1); scroll(); btn("Show my events")
        let search = app.textFields.firstMatch               // Discover: search
        if search.waitForExistence(timeout: 3) { search.tap(); search.typeText("kite"); pause(page)
            search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4)); pause(0.5); let k = app.keyboards.buttons["return"]; if k.exists { k.tap() }; pause(1) }
        btn("Filters")                                       // Filters sheet
        sw("Free events only"); sw("Stroller-friendly")
        btn("Show ")
        btn("Family Kite Flying Afternoon")                  // Event details
        scroll(); btn("I'm going", after: 1); btn("Register") // Registration confirmed
        btn("Done"); back()
        tab("Map"); btn("2 km", after: 1.5); btn("500 m", after: 1.5)
        tab("Saved"); btn("Past", after: 1.5); btn("Upcoming", after: 1.5)
        tab("Discover"); btn("Alerts"); btn("Done")          // Alerts
        tab("Community"); btn("Neighbourhood scavenger trail", after: 1); btn("Vote")
        mark("end")
    }

    func testOrganiser() {
        start()
        btn("I'm an organiser")                              // Organiser dashboard
        btn("New event")                                     // Create listing
        let name = app.textFields.firstMatch
        if name.waitForExistence(timeout: 3) { name.tap(); name.typeText("Family Picnic at the Waterway"); pause(page) }
        let c = app.navigationBars.buttons["Cancel"]; if c.waitForExistence(timeout: 2) { c.tap() }; pause(1)
        btn("Results")                                       // Poll results
        back()
        btn("Cancel event")                                  // Cancel + notify
        btn("Keep event", after: 1)
        mark("end")
    }
}

extension String {
    func appendLine(to path: String) throws {
        if let h = FileHandle(forWritingAtPath: path) { h.seekToEndOfFile(); h.write(data(using: .utf8)!); try h.close() }
        else { try write(toFile: path, atomically: true, encoding: .utf8) }
    }
}
