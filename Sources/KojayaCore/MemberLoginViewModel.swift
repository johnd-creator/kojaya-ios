import Combine
import Foundation

/// High-level screen state for member login.
enum MemberLoginState: Equatable, Sendable {
    case idle
    case loading
    case succeeded(LoginResponse)
    case failed(String)
}

/// Coordinates validation, single-flight login requests, cancellation, and retry.
@MainActor
final class MemberLoginViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published private(set) var fieldIssue: LoginIssue?
    @Published private(set) var state: MemberLoginState = .idle

    private var service: any LoginService
    private var activeTask: Task<Void, Never>?
    private var activeRequestID: UUID?

    init(service: any LoginService) {
        self.service = service
    }

    var isLoading: Bool {
        if case .loading = state {
            return true
        }
        return false
    }

    var failureMessage: String? {
        if case .failed(let message) = state {
            return message
        }
        return nil
    }

    var isShowingSuccess: Bool {
        if case .succeeded = state {
            return true
        }
        return false
    }

    /// Updates the offline simulation service when switching demo scenarios.
    func updateService(_ newService: any LoginService) {
        guard !isLoading else { return }
        service = newService
    }

    /// Validates inputs and starts a single-flight login request.
    ///
    /// Multiple rapid calls while a request is active are ignored so the
    /// underlying service is invoked only once.
    func submit() {
        guard !isLoading, activeTask == nil else { return }

        let request: MemberLogin
        do {
            request = try MemberLogin(email: email, password: password)
            fieldIssue = nil
        } catch let issue as LoginIssue {
            fieldIssue = issue
            state = .idle
            return
        } catch {
            fieldIssue = .invalidEmail
            state = .idle
            return
        }

        let requestID = UUID()
        activeRequestID = requestID
        state = .loading

        let currentService = service
        activeTask = Task { [weak self] in
            defer {
                if let self, self.activeRequestID == requestID {
                    self.activeRequestID = nil
                    self.activeTask = nil
                }
            }

            do {
                let response = try await currentService.login(request)
                guard let self, self.activeRequestID == requestID, !Task.isCancelled else {
                    return
                }
                self.password = ""
                self.state = .succeeded(response)
            } catch is CancellationError {
                return
            } catch let serviceError as LoginServiceError {
                guard let self, self.activeRequestID == requestID, !Task.isCancelled else {
                    return
                }
                self.state = .failed(serviceError.userMessage)
            } catch {
                guard let self, self.activeRequestID == requestID, !Task.isCancelled else {
                    return
                }
                self.state = .failed(LoginServiceError.unavailable.userMessage)
            }
        }
    }

    /// Retries the login request after a failure.
    func retry() {
        guard !isLoading else { return }
        state = .idle
        submit()
    }

    /// Dismisses a success or error state back to idle.
    func dismissOutcome() {
        guard !isLoading else { return }
        state = .idle
    }

    /// Cancels any in-flight login request so late responses never update UI state.
    func cancel() {
        activeRequestID = nil
        activeTask?.cancel()
        activeTask = nil
        if case .loading = state {
            state = .idle
        }
    }

    /// Clears a field-level validation message as the user edits inputs.
    func clearFieldIssue(for issue: LoginIssue) {
        if fieldIssue == issue {
            fieldIssue = nil
        }
    }
}
