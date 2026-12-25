import SwiftUI

/// Read-only member profile view (P06D) with masked sensitive bank details and logout action.
struct MemberProfileView: View {
    let state: MemberProfileState
    let onRetry: () -> Void
    let onOpenMemberCard: () -> Void
    let onLogout: () -> Void

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat profil...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Profil belum tersedia", systemImage: "person.crop.circle")
                } description: {
                    Text("Data profil anggota belum dapat ditampilkan.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses profil dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat profil", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let bundle):
                List {
                    Section("Identitas Anggota") {
                        if let name = bundle.member?.name ?? bundle.user?.name {
                            LabeledContent("Nama", value: name)
                        }
                        if let email = bundle.member?.email ?? bundle.user?.email {
                            LabeledContent("Email", value: email)
                        }
                        if let memberNo = bundle.member?.memberNo {
                            LabeledContent("No. Anggota", value: memberNo)
                        }
                        if let orgName = bundle.member?.organization?.name {
                            LabeledContent("Koperasi", value: orgName)
                        }
                        if let status = bundle.member?.status {
                            LabeledContent("Status", value: status)
                        }
                    }

                    if let bankName = bundle.member?.bankName {
                        Section("Informasi Bank") {
                            LabeledContent("Bank", value: bankName)
                            if let masked = bundle.member?.maskedBankAccountNumber {
                                LabeledContent("No. Rekening", value: masked)
                            }
                        }
                    }

                    Section {
                        Button("Lihat Kartu Anggota", action: onOpenMemberCard)
                        Button("Keluar dari akun", role: .destructive, action: onLogout)
                    }
                }
            }
        }
        .navigationTitle("Profil")
    }
}

#Preview {
    NavigationStack {
        MemberProfileView(
            state: .ready(
                bundle: MemberProfileBundle(
                    user: SessionUser(id: 1, name: "Anggota Demo", email: "demo@example.org"),
                    member: MemberProfileDetails(
                        id: 1,
                        memberNo: "KJ-DEMO-001",
                        name: "Anggota Demo",
                        email: "demo@example.org",
                        phone: nil,
                        address: nil,
                        status: "ACTIVE",
                        validationStatus: "APPROVED",
                        joinedAt: "2025-01-10",
                        membershipTypeLabel: "Anggota Biasa",
                        bankName: "Bank Contoh",
                        bankAccountNumber: "1234567890",
                        organization: MemberOrganization(id: "org-1", name: "Koperasi Jaya Bersama")
                    )
                )
            ),
            onRetry: {},
            onOpenMemberCard: {},
            onLogout: {}
        )
    }
}
