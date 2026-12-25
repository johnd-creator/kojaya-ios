import Foundation

enum LoginIssue: Error, Equatable, Sendable {
    case invalidEmail
    case missingPassword
}

struct MemberLogin: Encodable, Equatable, Sendable {
    let email: String
    let password: String
    let app = "member"

    init(email: String, password: String) throws {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, parts.allSatisfy({ !$0.isEmpty }),
              !trimmed.contains(where: { $0.isWhitespace }) else {
            throw LoginIssue.invalidEmail
        }
        guard !password.isEmpty else { throw LoginIssue.missingPassword }
        self.email = trimmed
        self.password = password
    }
}
