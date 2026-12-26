import XCTest
@testable import KojayaCore

final class QAEnvironmentTests: XCTestCase {
    func testAndroidStyleBaseDoesNotDuplicateAPIPath() throws {
        let env = try QAEnvironment(rawBaseURL: "https://qa.example.org/api/", allowedHosts: ["qa.example.org"])
        XCTAssertEqual(env.sessionURL.path, "/api/auth/session")
        XCTAssertEqual(env.memberAPIURL(pathSegments: ["member", "dashboard"]).path, "/api/v1/member/dashboard")
        XCTAssertThrowsError(try QAEnvironment(rawBaseURL: "https://qa.example.org/other", allowedHosts: ["qa.example.org"]))
    }

    func testAcceptsAllowlistedHTTPSHostAndBuildsLoginURL() throws {
        let env = try QAEnvironment(
            rawBaseURL: "https://qa.example.org/",
            allowedHosts: ["QA.example.org"]
        )

        XCTAssertEqual(env.loginURL.absoluteString, "https://qa.example.org/api/auth/login")
    }

    func testRejectsEmptyOrInvalidBaseURL() {
        XCTAssertThrowsError(try QAEnvironment(rawBaseURL: "   ", allowedHosts: ["qa.example.org"])) {
            XCTAssertEqual($0 as? QAEnvironmentError, .emptyBaseURL)
        }
        XCTAssertThrowsError(try QAEnvironment(rawBaseURL: "not a url", allowedHosts: ["qa.example.org"])) {
            XCTAssertEqual($0 as? QAEnvironmentError, .invalidURL)
        }
    }

    func testRejectsInsecureHTTPScheme() {
        XCTAssertThrowsError(
            try QAEnvironment(rawBaseURL: "http://qa.example.org", allowedHosts: ["qa.example.org"])
        ) {
            XCTAssertEqual($0 as? QAEnvironmentError, .insecureScheme)
        }
    }

    func testRejectsHostOutsideAllowlist() {
        XCTAssertThrowsError(
            try QAEnvironment(rawBaseURL: "https://other.example.org", allowedHosts: ["qa.example.org"])
        ) {
            XCTAssertEqual($0 as? QAEnvironmentError, .hostNotAllowed)
        }
    }

    func testRejectsURLWithCredentialsQueryOrFragment() {
        for raw in [
            "https://user:pass@qa.example.org",
            "https://qa.example.org?debug=1",
            "https://qa.example.org#section"
        ] {
            XCTAssertThrowsError(
                try QAEnvironment(rawBaseURL: raw, allowedHosts: ["qa.example.org"])
            ) {
                XCTAssertEqual($0 as? QAEnvironmentError, .unexpectedURLComponents)
            }
        }
    }
}
