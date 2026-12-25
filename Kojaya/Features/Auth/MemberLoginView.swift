import SwiftUI

struct MemberLoginView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var issue: String?
    @State private var showingDemo = false
    @FocusState private var field: Field?

    private enum Field: Hashable { case email, password }
    private let green = Color(red: 46 / 255, green: 125 / 255, blue: 50 / 255)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Kojaya", systemImage: "leaf.fill")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.green)
                    Text("Demo offline · Gunakan data fiktif. Tidak ada data yang dikirim.")
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)

                Section("Masuk ke akun anggota") {
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($field, equals: .email)
                        .submitLabel(.next)
                        .onSubmit { field = .password }
                    SecureField("Kata sandi", text: $password)
                        .focused($field, equals: .password)
                        .submitLabel(.go)
                        .onSubmit(validate)
                    if let issue {
                        Label(issue, systemImage: "exclamationmark.circle")
                            .foregroundStyle(.red)
                    }
                }

                Button(action: validate) {
                    Text("Coba masuk").bold().frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(green)
                .listRowBackground(Color.clear)
            }
            .alert("Format lolos pemeriksaan awal", isPresented: $showingDemo) {
                Button("Tutup", role: .cancel) {}
            } message: {
                Text("Belum terhubung ke server. Tidak ada sesi yang dibuat.")
            }
        }
    }

    private func validate() {
        do {
            _ = try MemberLogin(email: email, password: password)
            issue = nil
            field = nil
            password = ""
            showingDemo = true
        } catch LoginIssue.invalidEmail {
            issue = "Periksa alamat email."
            field = .email
        } catch {
            issue = "Isi kata sandi."
            field = .password
        }
    }
}

#Preview { MemberLoginView() }
