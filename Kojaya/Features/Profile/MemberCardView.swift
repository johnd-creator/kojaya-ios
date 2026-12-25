import SwiftUI

/// Read-only digital member card view (P06D) using the shared Kojaya brand logo.
///
/// Deliberately contains no payment QR codes or sensitive credentials.
struct MemberCardView: View {
    let memberName: String
    let memberNumber: String
    let statusLabel: String
    let organizationName: String?
    let joinedAt: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                KojayaBrandLogo(maxWidth: 190)

                VStack(alignment: .leading, spacing: 6) {
                    Text(memberName)
                        .font(.title2.bold())
                    Text(memberNumber)
                        .font(.headline.monospaced())
                        .foregroundStyle(.secondary)
                }

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Status")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(statusLabel)
                            .font(.subheadline.weight(.semibold))
                    }
                    Spacer()
                    if let joinedAt {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Bergabung")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(joinedAt)
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }

                if let organizationName {
                    Text(organizationName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(KojayaBrandColor.primaryGreen.opacity(0.35), lineWidth: 1.5)
            )
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Kartu Anggota")
    }
}

#Preview {
    NavigationStack {
        MemberCardView(
            memberName: "Anggota Demo",
            memberNumber: "KJ-DEMO-001",
            statusLabel: "Aktif",
            organizationName: "Koperasi Jaya Bersama",
            joinedAt: "2025-01-10"
        )
    }
}
