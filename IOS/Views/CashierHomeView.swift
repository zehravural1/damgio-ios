import SwiftUI
import SwiftData

/// Kasiyer girişi: e-posta, işletme sahibinin tanımladığı bir kasiyer kaydıyla
/// eşleşmezse veya hesap pasifse panel açılmaz.
struct CashierHomeView: View {
    let email: String

    @Query private var members: [ShopMember]

    init(email: String) {
        let normalized = email
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        self.email = normalized

        _members = Query(
            filter: #Predicate<ShopMember> { member in
                member.email == normalized
            }
        )
    }

    var body: some View {
        Group {
            if let member = members.first(where: { $0.role == .cashier }) {
                if member.isActive {
                    CashierPanel(member: member)
                } else {
                    ContentUnavailableView(
                        "Hesabın pasif",
                        systemImage: "person.crop.circle.badge.xmark",
                        description: Text("İşletme sahibi kasiyer hesabını pasife aldı.")
                    )
                }
            } else {
                ContentUnavailableView(
                    "Kasiyer yetkin yok",
                    systemImage: "lock.fill",
                    description: Text("\(email) için kasiyer kaydı bulunamadı. İşletme sahibi \"Kasiyer Yetkileri\" ekranından ekleyebilir.\n\nDemo: kasa@damgio.app")
                )
            }
        }
        .navigationTitle("Kasiyer Paneli")
    }
}

private struct CashierPanel: View {
    let member: ShopMember

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(member.name)
                        .font(.headline)
                    Text(member.shop?.name ?? "Tüm işletmeler")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Section("İşlemler") {
                NavigationLink {
                    CashierFindCardView(member: member)
                } label: {
                    Label(
                        NFCCardService.isAvailable ? "Kart Okut (QR / NFC)" : "Kart Okut (QR)",
                        systemImage: "qrcode.viewfinder"
                    )
                }

                NavigationLink {
                    CashierStampView(member: member)
                } label: {
                    Label("Müşteri Kartları", systemImage: "person.crop.rectangle.stack")
                }

                if member.can(.viewHistory) {
                    NavigationLink {
                        StampEventHistoryView(shop: member.shop)
                    } label: {
                        Label("İşlem Geçmişi", systemImage: "clock.arrow.circlepath")
                    }
                } else {
                    Label("İşlem Geçmişi (yetkin yok)", systemImage: "lock")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Yetkilerin") {
                ForEach(CashierPermission.allCases) { permission in
                    let allowed = member.can(permission)

                    Label {
                        Text(permission.title)
                    } icon: {
                        Image(systemName: allowed ? "checkmark.circle.fill" : "xmark.circle")
                            .foregroundStyle(allowed ? Color.green : Color.red)
                    }
                    .accessibilityLabel("\(permission.title): \(allowed ? "açık" : "kapalı")")
                }
            }
        }
    }
}
