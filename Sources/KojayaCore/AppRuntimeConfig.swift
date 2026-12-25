import Foundation

/// Runtime mode resolved at app launch without hardcoding QA or production hosts in git.
enum AppRuntimeMode: Equatable, Sendable {
    case simulation
    case qa(QAEnvironment)
    case invalidQAConfiguration(QAEnvironmentError)

    var environmentBadge: String? {
        switch self {
        case .simulation:
            return nil
        case .qa:
            return "Mode QA"
        case .invalidQAConfiguration:
            return "QA Tidak Valid"
        }
    }
}

/// Reads optional local QA configuration from Info.plist keys (`KOJAYA_QA_BASE_URL`
/// and comma-separated `KOJAYA_QA_ALLOWED_HOSTS`).
///
/// - When both keys are absent or blank, defaults to offline `.simulation`.
/// - When either key is provided, validates strictly and fails closed on error
///   rather than silently falling back to simulation.
enum AppRuntimeConfig {
    static let baseURLKey = "KOJAYA_QA_BASE_URL"
    static let allowedHostsKey = "KOJAYA_QA_ALLOWED_HOSTS"

    static func resolve(infoDictionary: [String: Any]?) -> AppRuntimeMode {
        let rawBaseURL = (infoDictionary?[baseURLKey] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let rawAllowlist = (infoDictionary?[allowedHostsKey] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if rawBaseURL.isEmpty && rawAllowlist.isEmpty {
            return .simulation
        }

        let allowedHosts = Set(
            rawAllowlist
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        )

        do {
            let environment = try QAEnvironment(
                rawBaseURL: rawBaseURL,
                allowedHosts: allowedHosts
            )
            return .qa(environment)
        } catch let error as QAEnvironmentError {
            return .invalidQAConfiguration(error)
        } catch {
            return .invalidQAConfiguration(.invalidURL)
        }
    }
}
