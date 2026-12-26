import XCTest

final class MemberJourneyTests: XCTestCase {
    @MainActor
    func testOfflineJourney() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let email = app.textFields.firstMatch
        XCTAssertTrue(email.waitForExistence(timeout: 30))
        // Refuse to type even dummy credentials into a QA build.
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Demo offline'")).firstMatch.exists)
        capture("01-login")
        email.tap()
        email.typeText("demo@example.org")
        let password = app.secureTextFields.firstMatch
        password.tap()
        password.typeText("contoh123\n")
        let savings = app.buttons["Simpanan"]
        XCTAssertTrue(savings.waitForExistence(timeout: 15))
        capture("02-beranda")
        if !savings.isHittable { app.swipeUp() }
        savings.tap()
        XCTAssertTrue(app.staticTexts["Total Saldo Simpanan"].waitForExistence(timeout: 10))
        capture("03-simpanan")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let logout = app.buttons["Keluar dari akun"]
        XCTAssertTrue(logout.waitForExistence(timeout: 10))
        logout.tap()
        XCTAssertTrue(email.waitForExistence(timeout: 10))
        XCTAssertNotEqual(email.value as? String, "demo@example.org")
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
