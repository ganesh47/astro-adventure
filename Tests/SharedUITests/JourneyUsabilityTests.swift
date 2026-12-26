import XCTest

#if os(iOS)
    import UIKit
#endif

@MainActor
final class JourneyUsabilityTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        #if os(iOS)
            XCUIDevice.shared.orientation = .landscapeLeft
        #endif
        app.launchArguments = ["--ui-testing", "--reset-ui-testing-progress"]
        app.launch()
        XCTAssertTrue(app.buttons["adventure.begin"].waitForExistence(timeout: 10))
    }

    func testWelcomeHeaderSavedResumeAndCompletePhotoDetail() {
        select("playground.passport")
        XCTAssertTrue(
            app.staticTexts["Your world stamps appear here as you complete adventures."].exists)
        select("passport.close")
        #if os(iOS)
            for id in ["playground.passport", "explorer.mode"] {
                XCTAssertGreaterThanOrEqual(app.buttons[id].frame.height, 44)
            }
        #endif
        select("adventure.begin")
        XCTAssertEqual(app.buttons["adventure.explore"].label, "Explore Mercury")
        select("destination.mercury")
        #if os(iOS)
            select("adventure.explore")
        #endif
        select("safari.showMe")
        select("safari.options")
        select("safari.resume")
        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        let resume = app.buttons["safari.return"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        XCTAssertTrue(resume.label.hasPrefix("Continue "))
        XCTAssertLessThan(resume.frame.minY, app.buttons["adventure.begin"].frame.minY)
        #if os(tvOS)
            XCTAssertTrue(resume.hasFocus)
        #endif
        select("safari.return")
        select("safari.resume")
        select("safari.next")
        for _ in 0..<2 {
            select("safari.showMe")
            select("safari.next")
        }
        select("safari.worlds")
        XCTAssertEqual(app.buttons["adventure.explore"].label, "Explore Mercury")
        select("playground.passport")
        select("passport.photo.mercury-photo-craters")
        let fact = app.staticTexts["passport.photo.fact"]
        XCTAssertTrue(fact.waitForExistence(timeout: 5))
        XCTAssertTrue(fact.label.hasSuffix("Mercury from far away."))
        XCTAssertGreaterThan(fact.frame.height, 30, "The full fact must wrap rather than truncate")
        XCTAssertTrue(app.buttons["passport.photo.close"].isHittable)
        capture("Complete saved-photo fact and reachable close")
        select("passport.photo.close")
        select("passport.close")
    }

    func testPhotoClueRespondsToLargerAccessibilityText() throws {
        #if os(iOS)
            select("adventure.begin")
            select("destination.mercury")
            select("adventure.explore")
            let defaultHeight = app.staticTexts["safari.clue"].frame.height
            app.terminate()
            app.launchArguments = [
                "--ui-testing", "-UIPreferredContentSizeCategoryName",
                "UICTContentSizeCategoryAccessibilityXXXL",
            ]
            app.launch()
            select("safari.return")
            select("safari.resume")
            let clue = app.staticTexts["safari.clue"]
            XCTAssertTrue(clue.waitForExistence(timeout: 5))
            capture("Photo clue at largest accessibility text")
            XCTAssertGreaterThan(clue.frame.height, defaultHeight + 2)
            select("safari.showMe")
            XCTAssertTrue(app.buttons["safari.next"].waitForExistence(timeout: 5))
        #else
            throw XCTSkip("Accessibility text-size regression is specific to iOS and iPadOS")
        #endif
    }

    private func select(_ id: String) {
        let target = app.buttons[id]
        XCTAssertTrue(target.waitForExistence(timeout: 10), "Missing \(id)")
        #if os(tvOS)
            var previous: CGRect?
            var wasHorizontal = false
            for _ in 0..<40 {
                if target.hasFocus { break }
                let focused = app.buttons.matching(NSPredicate(format: "hasFocus == true"))
                    .firstMatch
                guard focused.exists else {
                    XCUIRemote.shared.press(.down)
                    continue
                }
                let dx = target.frame.midX - focused.frame.midX
                let dy = target.frame.midY - focused.frame.midY
                var horizontal =
                    target.frame.minX > focused.frame.maxX
                    || target.frame.maxX < focused.frame.minX || abs(dy) < 35
                if previous == focused.frame { horizontal = !wasHorizontal }
                previous = focused.frame
                wasHorizontal = horizontal
                XCUIRemote.shared.press(
                    horizontal ? (dx > 0 ? .right : .left) : (dy > 0 ? .down : .up))
                _ = XCTWaiter.wait(
                    for: [
                        XCTNSPredicateExpectation(
                            predicate: NSPredicate(format: "hasFocus == true"), object: target)
                    ], timeout: 0.25)
            }
            XCTAssertTrue(target.hasFocus, "Remote focus: \(id)")
            XCUIRemote.shared.press(.select)
        #else
            for _ in 0..<14 {
                var viewport = app.frame.insetBy(dx: 12, dy: 12)
                let pause = app.buttons["adventure.pause"]
                if id != "adventure.pause", pause.exists, pause.isHittable {
                    viewport.size.height = max(
                        0, min(viewport.maxY, pause.frame.minY - 8) - viewport.minY)
                }
                if target.isHittable,
                    viewport.contains(CGPoint(x: target.frame.midX, y: target.frame.midY))
                {
                    break
                }
                let scroll = app.scrollViews.firstMatch
                if target.frame.midY < viewport.midY {
                    scroll.swipeDown()
                } else {
                    scroll.swipeUp()
                }
            }
            XCTAssertTrue(target.isHittable)
            target.tap()
        #endif
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
