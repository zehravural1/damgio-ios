import SwiftUI
import SwiftData

/// İşletme sahibi: kasiyerleri listeler, ekler ve yetkilerini düzenler.
struct CashierPermissionsView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \ShopMember.name)
    private var members: [ShopMember]

    var body: some View {
        List {
            if members.isEmpty {
                ContentUnavailableView(
                    "Henüz kasiyer yok",
                    systemImage: "person.badge.key",
                    description: Text("Sağ üstteki + ile kasiyer ekle.")
                )
            }

            ForEach(members) { member in
                NavigationLink {
                    CashierMemberFormView(member: member)
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(member.name)
                                .font(.headline)

                            if !member.isActive {
                                Text("Pasif")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.red.opacity(0.15), in: Capsule())
                            }
                        }

                        Text(member.email)
                            .font(.caption)
                            .foregroundStyle(Color.damgioSecondary)

                        HStack(spacing: 12) {
                            ForEach(CashierPermission.allCases) { permission in
                                Image(systemName: permission.systemImage)
                                    .foregroundStyle(member.can(permission) ? Color.damgioGreen : Color.gray.opacity(0.35))
                                    .accessibilityLabel("\(permission.title): \(member.can(permission) ? "açık" : "kapalı")")
                            }
                        }
                        .font(.caption)
                    }
                    .padding(.vertical, 2)
                }
                .swipeActions {
                    Button(role: .destructive) {
                        context.delete(member)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle("Kasiyer Yetkileri")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    CashierMemberFormView()
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Kasiyer ekle")
            }
        }
    }
}

struct CashierMemberFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Shop.name)
    private var shops: [Shop]

    @Query private var allMembers: [ShopMember]

    let member: ShopMember?

    @State private var name: String
    @State private var email: String
    @State private var selectedShop: Shop?
    @State private var isActive: Bool
    @State private var canAddStamp: Bool
    @State private var canRedeemReward: Bool
    @State private var canViewHistory: Bool

    init(member: ShopMember? = nil) {
        self.member = member
        _name = State(initialValue: member?.name ?? "")
        _email = State(initialValue: member?.email ?? "")
        _selectedShop = State(initialValue: member?.shop)
        _isActive = State(initialValue: member?.isActive ?? true)
        _canAddStamp = State(initialValue: member?.canAddStamp ?? true)
        _canRedeemReward = State(initialValue: member?.canRedeemReward ?? false)
        _canViewHistory = State(initialValue: member?.canViewHistory ?? true)
    }

    private var normalizedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var emailError: String? {
        guard !normalizedEmail.isEmpty else { return nil }

        guard normalizedEmail.contains("@"), normalizedEmail.contains(".") else {
            return "Geçerli bir e-posta adresi gir."
        }

        let isTaken = allMembers.contains { other in
            other.email == normalizedEmail &&
            other.persistentModelID != member?.persistentModelID
        }

        return isTaken ? "Bu e-posta ile kayıtlı bir kasiyer zaten var." : nil
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !normalizedEmail.isEmpty &&
        emailError == nil
    }

    var body: some View {
        Form {
            Section(title: "Kasiyer Bilgileri") {
                TextField("Ad Soyad", text: $name)

                TextField("E-posta", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                if let emailError {
                    Text(emailError)
                        .font(.caption)
                        .foregroundStyle(Color.damgioRed)
                }
            }

            Section(title: "Şube") {
                Picker("İşletme", selection: $selectedShop) {
                    Text("Tüm işletmeler")
                        .tag(nil as Shop?)

                    ForEach(shops) { shop in
                        Text(shop.name)
                            .tag(shop as Shop?)
                    }
                }
            }

            Section {
                Toggle("Hesap aktif", isOn: $isActive)
            } footer: {
                Text("Pasif kasiyer giriş yapsa da hiçbir işlem yapamaz.")
            }

            Section(title: "Yetkiler") {
                Toggle(isOn: $canAddStamp) {
                    Label(CashierPermission.addStamp.title, systemImage: CashierPermission.addStamp.systemImage)
                }

                Toggle(isOn: $canRedeemReward) {
                    Label(CashierPermission.redeemReward.title, systemImage: CashierPermission.redeemReward.systemImage)
                }

                Toggle(isOn: $canViewHistory) {
                    Label(CashierPermission.viewHistory.title, systemImage: CashierPermission.viewHistory.systemImage)
                }
            }
            .disabled(!isActive)

            Button(member == nil ? "Kasiyeri Kaydet" : "Değişiklikleri Kaydet") {
                save()
                dismiss()
            }
            .disabled(!canSave)
        }
        .navigationTitle(member == nil ? "Yeni Kasiyer" : "Kasiyeri Düzenle")
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)

        if let member {
            member.name = trimmedName
            member.email = normalizedEmail
            member.shop = selectedShop
            member.isActive = isActive
            member.canAddStamp = canAddStamp
            member.canRedeemReward = canRedeemReward
            member.canViewHistory = canViewHistory
        } else {
            context.insert(
                ShopMember(
                    name: trimmedName,
                    email: normalizedEmail,
                    role: .cashier,
                    isActive: isActive,
                    canAddStamp: canAddStamp,
                    canRedeemReward: canRedeemReward,
                    canViewHistory: canViewHistory,
                    shop: selectedShop
                )
            )
        }

        try? context.save()
    }
}
