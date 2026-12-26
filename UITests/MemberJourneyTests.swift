import XCTest

final class MemberJourneyTests: XCTestCase {
    @MainActor
    func testLargeTextValidation() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL",
                               "-KojayaDarkPreview"]
        app.launch()
        let email = app.textFields.firstMatch
        XCTAssertTrue(email.waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Demo offline'")).firstMatch.exists)
        let password = app.secureTextFields.firstMatch
        if !password.isHittable { app.swipeUp() }
        password.tap()
        password.typeText("contoh123\n")
        let error = app.descendants(matching: .any).matching(identifier: "login.validation").firstMatch
        XCTAssertTrue(error.waitForExistence(timeout: 10))
        XCTAssertEqual(error.label, "Periksa alamat email.")
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 5))
        let visible = NSPredicate { _, _ in
            error.frame.minY > 0 && error.frame.maxY <= keyboard.frame.minY + 1
        }
        let position = XCTNSPredicateExpectation(predicate: visible, object: error)
        XCTAssertEqual(XCTWaiter.wait(for: [position], timeout: 5), .completed)
        capture("05-validasi")
    }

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
        let transactions = app.buttons["Transaksi"]
        XCTAssertTrue(transactions.waitForExistence(timeout: 10))
        if !transactions.isHittable { app.swipeUp() }
        transactions.tap()
        let next = app.buttons["Halaman berikutnya"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        next.tap()
        XCTAssertTrue(app.staticTexts["Halaman 2 dari 2"].waitForExistence(timeout: 10))
        XCTAssertFalse(next.isEnabled)
        capture("04-transaksi")
        app.buttons["Halaman sebelumnya"].tap()
        XCTAssertTrue(app.staticTexts["Halaman 1 dari 2"].waitForExistence(timeout: 10))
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
