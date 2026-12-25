import XCTest
@testable import KojayaCore

final class LoginResponseTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testDecodeMinimalLoginFixture() throws {
        let json = """
        {"token_type":"Bearer","token":"fixture-only","abilities":[],"user":{"id":1,"name":"Anggota Demo","email":"demo@example.org"},"member_status":null}
        """

        let response = try decoder.decode(LoginResponse.self, from: Data(json.utf8))

        XCTAssertEqual(response.tokenType, "Bearer")
        XCTAssertEqual(response.token, "fixture-only")
        XCTAssertEqual(response.abilities, [])
        XCTAssertEqual(
            response.user,
            SessionUser(id: 1, name: "Anggota Demo", email: "demo@example.org")
        )
        XCTAssertNil(response.memberStatus)
        XCTAssertNil(response.validationStatus)
        XCTAssertNil(response.lifecycleExperience)
        XCTAssertNil(response.onboardingNextStep)
        XCTAssertNil(response.authResult)
    }

    func testDecodeFullMemberPayloadWithUnknownFieldsAndNoSessionKey() throws {
        let json = """
        {
          "token_type": "Bearer",
          "token": "fixture-token-value",
          "abilities": ["profile:read", "savings:read"],
          "auth_result": "login_existing",
          "user": {
            "id": 7,
            "name": "Anggota Contoh",
            "email": "anggota@example.org",
            "roles": ["member"],
            "employee_id": null,
            "cooperative_member_id": 42,
            "future_user_field": "ignored"
          },
          "member_status": "active",
          "validation_status": "approved",
          "lifecycle_experience": "active",
          "onboarding_next_step": "dashboard",
          "future_root_field": 123
        }
        """

        let response = try decoder.decode(LoginResponse.self, from: Data(json.utf8))

        XCTAssertEqual(response.abilities, ["profile:read", "savings:read"])
        XCTAssertEqual(response.authResult, "login_existing")
        XCTAssertEqual(response.user?.cooperativeMemberID, 42)
        XCTAssertNil(response.user?.employeeID)
        XCTAssertEqual(response.user?.roles, ["member"])
        XCTAssertEqual(response.memberStatus, "active")
        XCTAssertEqual(response.validationStatus, "approved")
        XCTAssertEqual(response.lifecycleExperience, "active")
        XCTAssertEqual(response.onboardingNextStep, "dashboard")
    }

    func testDecodeRejectsMissingToken() {
        let json = """
        {"token_type":"Bearer","abilities":[],"user":{"id":1,"name":"Anggota Demo","email":"demo@example.org"}}
        """

        XCTAssertThrowsError(try decoder.decode(LoginResponse.self, from: Data(json.utf8))) { error in
            guard case DecodingError.keyNotFound(let key, _) = error else {
                return XCTFail("Expected keyNotFound for token, got \(error)")
            }
            XCTAssertEqual(key.stringValue, "token")
        }
    }

    func testDecodeRejectsEmptyOrWhitespaceToken() {
        for rawToken in ["", " ", "\\n\\t "] {
            let json = """
            {"token_type":"Bearer","token":"\(rawToken)","abilities":[]}
            """
            XCTAssertThrowsError(try decoder.decode(LoginResponse.self, from: Data(json.utf8))) { error in
                XCTAssertEqual(error as? LoginResponseError, .emptyToken)
            }
        }
    }

    func testDecodeRejectsSessionEndpointTokenObject() {
        let sessionJSON = """
        {
          "user": {
            "id": 1,
            "name": "Anggota Demo",
            "email": "demo@example.org",
            "roles": ["member"]
          },
          "token": {
            "name": "Kojayaku Mobile",
            "abilities": ["profile:read"],
            "token_app": "member",
            "token_version": 1
          }
        }
        """

        XCTAssertThrowsError(try decoder.decode(LoginResponse.self, from: Data(sessionJSON.utf8))) { error in
            guard case DecodingError.typeMismatch = error else {
                return XCTFail("Expected typeMismatch when token is an object, got \(error)")
            }
        }
    }
}
