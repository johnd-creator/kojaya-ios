import Foundation

/// Validation failures when loading a local QA environment configuration.
enum QAEnvironmentError: Error, Equatable, Sendable {
    case emptyBaseURL
    case invalidURL
    case insecureScheme
    case hostNotAllowed
    case unexpectedURLComponents
}

/// Validated HTTPS base URL restricted to an explicit allowlist of QA hosts.
///
/// No hostnames are hardcoded in the public repository; local QA builds supply
/// both the URL and allowlist via local configuration.
struct QAEnvironment: Equatable, Sendable {
    let baseURL: URL
    let allowedHosts: Set<String>

    init(rawBaseURL: String, allowedHosts: Set<String>) throws {
        let trimmed = rawBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw QAEnvironmentError.emptyBaseURL
        }

        let normalizedAllowlist = Set(
            allowedHosts
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                .filter { !$0.isEmpty }
        )

        guard let components = URLComponents(string: trimmed),
              let url = components.url,
              let scheme = components.scheme?.lowercased(),
              !scheme.isEmpty else {
            throw QAEnvironmentError.invalidURL
        }

        guard scheme == "https" else {
            throw QAEnvironmentError.insecureScheme
        }

        guard components.user == nil,
              components.password == nil,
              components.query == nil,
              components.fragment == nil else {
            throw QAEnvironmentError.unexpectedURLComponents
        }

        guard let host = components.host?.lowercased(),
              !host.isEmpty,
              normalizedAllowlist.contains(host) else {
            throw QAEnvironmentError.hostNotAllowed
        }

        // Accept the Android-style /api/ base without adding a second /api.
        guard ["", "/", "/api", "/api/"].contains(components.percentEncodedPath),
              let origin = URL(string: "/", relativeTo: url)?.absoluteURL else {
            throw QAEnvironmentError.unexpectedURLComponents
        }
        self.baseURL = origin
        self.allowedHosts = normalizedAllowlist
    }

    var loginURL: URL {
        baseURL.appendingPathComponent("api").appendingPathComponent("auth").appendingPathComponent("login")
    }

    var sessionURL: URL {
        baseURL.appendingPathComponent("api").appendingPathComponent("auth").appendingPathComponent("session")
    }

    var logoutURL: URL {
        baseURL.appendingPathComponent("api").appendingPathComponent("auth").appendingPathComponent("logout")
    }

    func memberAPIURL(pathSegments: [String]) -> URL {
        var url = baseURL.appendingPathComponent("api").appendingPathComponent("v1")
        for segment in pathSegments {
            url = url.appendingPathComponent(segment)
        }
        return url
    }
}
