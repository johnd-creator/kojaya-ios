import XCTest
@testable import KojayaCore

final class MemberLoginTests: XCTestCase {
    func testMinimalMemberPayload() throws {
        let login = try MemberLogin(email: " demo@example.org\n", password: " demo ")
        let data = try JSONEncoder().encode(login)
        XCTAssertEqual(try JSONDecoder().decode([String: String].self, from: data),
                       ["email": "demo@example.org", "password": " demo ", "app": "member"])
    }

    func testMalformedEmails() {
        for email in ["", "@", "agy@", "@example.org", "a b@example.org", "a\nb@example.org", "a@@example.org"] {
            XCTAssertThrowsError(try MemberLogin(email: email, password: "demo")) {
                XCTAssertEqual($0 as? LoginIssue, .invalidEmail)
            }
        }
    }

    func testEmptyPassword() {
        XCTAssertThrowsError(try MemberLogin(email: "demo@example.org", password: "")) {
            XCTAssertEqual($0 as? LoginIssue, .missingPassword)
        }
    }
}
