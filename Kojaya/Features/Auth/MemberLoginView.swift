import SwiftUI

struct MemberLoginView: View {
    @StateObject private var viewModel: MemberLoginViewModel
    @State private var scenario: SimulatedLoginScenario = .success
    @FocusState private var field: Field?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let environmentBadge: String?
    private let showsSimulationPicker: Bool
    private let loginNotice: String?
    private let makeScenarioService: ((SimulatedLoginScenario) -> any LoginService)?
    private let onAuthenticated: ((LoginResponse) -> Void)?

    private enum Field: Hashable { case email, password }

    init(
        service: any LoginService = SimulatedLoginService(),
        environmentBadge: String? = nil,
        showsSimulationPicker: Bool = true,
        loginNotice: String? = nil,
        makeScenarioService: ((SimulatedLoginScenario) -> any LoginService)? = nil,
        onAuthenticated: ((LoginResponse) -> Void)? = nil
    ) {
        _viewModel = StateObject(wrappedValue: MemberLoginViewModel(service: service))
        self.environmentBadge = environmentBadge
        self.showsSimulationPicker = showsSimulationPicker
        self.loginNotice = loginNotice
        self.makeScenarioService = makeScenarioService
        self.onAuthenticated = onAuthenticated
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(alignment: .center) {
                        KojayaBrandLogo()
                        if let environmentBadge {
                            Spacer()
                            Text(environmentBadge)
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.orange.opacity(0.18), in: Capsule())
                                .foregroundStyle(.orange)
                                .accessibilityLabel("Lingkungan \(environmentBadge)")
                        }
                    }
                    Text(
                        showsSimulationPicker
                            ? "Demo offline · Gunakan data fiktif. Tidak ada data yang dikirim."
                            : "Masuk menggunakan akun anggota terverifikasi."
                    )
                    .foregroundStyle(.secondary)
                    if let loginNotice {
                        Label(loginNotice, systemImage: "info.circle")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Color.clear)

                Section("Masuk ke akun anggota") {
                    TextField("Email", text: $viewModel.email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .disabled(viewModel.isLoading)
                        .focused($field, equals: .email)
                        .submitLabel(.next)
                        .onSubmit { field = .password }
                        .onChange(of: viewModel.email) { _, _ in
                            viewModel.clearFieldIssue(for: .invalidEmail)
                        }

                    SecureField("Kata sandi", text: $viewModel.password)
                        .disabled(viewModel.isLoading)
                        .focused($field, equals: .password)
                        .submitLabel(.go)
                        .onSubmit(submit)
                        .onChange(of: viewModel.password) { _, _ in
                            viewModel.clearFieldIssue(for: .missingPassword)
                        }

                    if !dynamicTypeSize.isAccessibilitySize, let issueText = fieldIssueMessage {
                        validationMessage(issueText)
                    }
                }

                if showsSimulationPicker {
                    Section("Skenario simulasi offline") {
                        Picker("Hasil simulasi", selection: $scenario) {
                            ForEach(SimulatedLoginScenario.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .disabled(viewModel.isLoading)
                        .onChange(of: scenario) { _, newScenario in
                            let updated = makeScenarioService?(newScenario)
                                ?? SimulatedLoginService(scenario: newScenario)
                            viewModel.updateService(updated)
                        }
                    }
                }

                if let failureMessage = viewModel.failureMessage {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(failureMessage, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Button("Coba lagi", action: retry)
                                .buttonStyle(.bordered)
                                .disabled(viewModel.isLoading)
                        }
                        .accessibilityElement(children: .contain)
                    }
                }

                Button(action: submit) {
                    if viewModel.isLoading {
                        HStack(spacing: 8) {
                            ProgressView()
                                .tint(.white)
                            Text("Memproses...")
                                .bold()
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        Text("Coba masuk")
                            .bold()
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(KojayaBrandColor.primaryGreen)
                .disabled(viewModel.isLoading)
                .listRowBackground(Color.clear)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if dynamicTypeSize.isAccessibilitySize, let issueText = fieldIssueMessage {
                    validationMessage(issueText)
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(.regularMaterial)
                }
            }
            .onChange(of: viewModel.fieldIssue) { _, issue in
                switch issue {
                case .invalidEmail:
                    field = .email
                case .missingPassword:
                    field = .password
                case nil:
                    break
                }
            }
            .onChange(of: viewModel.state) { _, newState in
                if case .succeeded(let response) = newState,
                   let onAuthenticated {
                    viewModel.dismissOutcome()
                    onAuthenticated(response)
                }
            }
            .onDisappear {
                viewModel.cancel()
            }
            .alert(
                "Simulasi berhasil",
                isPresented: Binding(
                    get: { onAuthenticated == nil && viewModel.isShowingSuccess },
                    set: { isPresented in
                        if !isPresented {
                            viewModel.dismissOutcome()
                        }
                    }
                )
            ) {
                Button("Tutup", role: .cancel) {
                    viewModel.dismissOutcome()
                }
            } message: {
                Text(
                    showsSimulationPicker
                        ? "Belum terhubung ke server. Tidak ada sesi yang dibuat."
                        : "Token sesi telah disimpan dengan aman di perangkat ini."
                )
            }
        }
    }

    private func validationMessage(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.circle")
            .foregroundStyle(.red)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(message)
            .accessibilityIdentifier("login.validation")
    }

    private var fieldIssueMessage: String? {
        switch viewModel.fieldIssue {
        case .invalidEmail:
            return "Periksa alamat email."
        case .missingPassword:
            return "Isi kata sandi."
        case nil:
            return nil
        }
    }

    private func submit() {
        guard !viewModel.isLoading else { return }
        field = nil
        viewModel.submit()
    }

    private func retry() {
        guard !viewModel.isLoading else { return }
        field = nil
        viewModel.retry()
    }
}

#Preview {
    MemberLoginView(service: SimulatedLoginService())
}
