import SwiftUI
import SwiftData

/// Tek bir müşteri kartında kasiyer işlemleri. Butonlar kasiyerin yetkilerine göre açılır.
/// `member` nil ise işletme sahibi gibi davranır (tüm yetkiler açık).
struct CashierCardDetailView: View {
    let card: StampCard
    let member: ShopMember?

    @Environment(\.modelContext) private var context

    @State private var feedback: FeedbackMessage?
    @State private var showRedeemConfirmation = false

    init(card: StampCard, member: ShopMember?) {
        self.card = card
        self.member = member
    }

    private func allowed(_ permission: CashierPermission) -> Bool {
        member?.can(permission) ?? true
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.customerName)
                        .font(.title3.bold())

                    Text(card.program?.name ?? "Program belirtilmemiş")
                        .foregroundStyle(.secondary)

                    Text(card.cardCode)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)

                    if let program = card.program {
                        HStack {
                            Text("Damga")
                            Spacer()
                            Text("\(card.stampCount)/\(program.requiredStamps)")
                                .fontWeight(.semibold)
                        }
                        .padding(.top, 6)

                        ProgressView(
                            value: Double(min(card.stampCount, program.requiredStamps)),
                            total: Double(max(program.requiredStamps, 1))
                        )

                        Label(
                            "Kullanılabilir ödül: \(card.availableRewards)",
                            systemImage: "gift"
                        )
                        .foregroundStyle(card.availableRewards > 0 ? Color.green : Color.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("İşlemler") {
                actionButton(
                    title: "Damga ekle",
                    systemImage: "plus.circle.fill",
                    permission: .addStamp,
                    isPossible: canAddStamp
                ) {
                    try StampCardService.addStamp(to: card, by: member, context: context)

                    NotificationService.notifyStampAdded(to: card)
                    showStampFeedback()
                }

                actionButton(
                    title: "Ödülü kullan",
                    systemImage: "gift.fill",
                    permission: .redeemReward,
                    isPossible: card.availableRewards > 0
                ) {
                    showRedeemConfirmation = true
                }
            }

            if allowed(.viewHistory) {
                Section("Son işlemler") {
                    if card.events.isEmpty {
                        Text("Bu kartta henüz işlem yok.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(card.sortedEvents.prefix(5)) { event in
                            StampEventRow(event: event, showCustomer: false)
                        }

                        NavigationLink("Tüm geçmişi gör") {
                            StampEventHistoryView(card: card)
                        }
                    }
                }
            }
        }
        .navigationTitle("Müşteri Kartı")
        .animation(.default, value: card.stampCount)
        .feedbackBanner($feedback)
        .confirmationDialog(
            "Ödül kullanılsın mı?",
            isPresented: $showRedeemConfirmation,
            titleVisibility: .visible
        ) {
            Button("Ödülü kullan") {
                redeem()
            }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("\(card.program?.reward ?? "Ödül") verilecek ve kart sıfırlanacak. Bu işlem geri alınamaz.")
        }
    }

    private var canAddStamp: Bool {
        guard let program = card.program else { return false }
        return program.requiredStamps > 0 && card.stampCount < program.requiredStamps
    }

    @ViewBuilder
    private func actionButton(
        title: String,
        systemImage: String,
        permission: CashierPermission,
        isPossible: Bool,
        action: @escaping () throws -> Void
    ) -> some View {
        if allowed(permission) {
            Button {
                do {
                    try action()
                } catch {
                    show(.error, "İşlem yapılamadı", error.localizedDescription)
                }
            } label: {
                Label(title, systemImage: systemImage)
            }
            .disabled(!isPossible)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Label(title, systemImage: "lock.fill")
                    .foregroundStyle(.secondary)
                Text("Yetkin yok — işletme sahibi açabilir.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func redeem() {
        do {
            try StampCardService.redeemReward(for: card, by: member, context: context)
            NotificationService.notifyRewardRedeemed(for: card)
            show(.success, "Ödül kullanıldı", "Kart sıfırlandı. Yeni damga eklenebilir.")
        } catch {
            show(.error, "İşlem yapılamadı", error.localizedDescription)
        }
    }

    private func showStampFeedback() {
        guard let program = card.program else { return }
        let remaining = program.requiredStamps - card.stampCount

        if remaining == 0 {
            show(.reward, "Ödül kazanıldı 🎉", "\(card.customerName): \(program.reward)")
        } else {
            show(
                .success,
                "Damga eklendi · \(card.stampCount)/\(program.requiredStamps)",
                "Ödüle \(remaining) damga kaldı."
            )
        }
    }

    private func show(_ style: FeedbackMessage.Style, _ title: String, _ detail: String) {
        feedback = FeedbackMessage(style: style, title: title, detail: detail)
    }
}
