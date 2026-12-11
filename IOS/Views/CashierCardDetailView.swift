import SwiftUI
import SwiftData

/// Tek bir müşteri kartında kasiyer işlemleri. Butonlar kasiyerin yetkilerine göre açılır.
/// `member` nil ise işletme sahibi gibi davranır (tüm yetkiler açık).
///
/// Hafta 7: damga yuvaları animasyonu, alert yerine üst banner, damgayı "Geri al",
/// ödül kullanmadan önce onay, müşteriye bildirim, işletme sahibi için NFC etikete yazma.
struct CashierCardDetailView: View {
    let card: StampCard
    let member: ShopMember?

    @Environment(\.modelContext) private var context

    @State private var feedback: FeedbackMessage?
    @State private var confirmRedeem = false
    @State private var nfc = NFCCardService()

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
                                .contentTransition(.numericText())
                        }
                        .padding(.top, 6)

                        StampDotsView(filled: card.stampCount, total: program.requiredStamps)
                            .padding(.vertical, 4)

                        Text(StampDotsView.remainingText(filled: card.stampCount, total: program.requiredStamps))
                            .font(.subheadline)
                            .foregroundStyle(card.availableRewards > 0 ? Color.green : Color.secondary)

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
                    addStamp()
                }

                actionButton(
                    title: "Ödülü kullan",
                    systemImage: "gift.fill",
                    permission: .redeemReward,
                    isPossible: card.availableRewards > 0
                ) {
                    confirmRedeem = true
                }
            }

            if member == nil {
                Section {
                    Button {
                        writeNFCTag()
                    } label: {
                        Label("Kartı NFC etikete yaz", systemImage: "wave.3.right.circle")
                    }
                    .disabled(!NFCCardService.isAvailable)
                } footer: {
                    Text(NFCCardService.isAvailable
                         ? "Müşteriye anahtarlık veya etiket vermek için. Etiket okutulunca bu kart açılır."
                         : "Bu cihazda NFC yok (ör. Simülatör).")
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
            isPresented: $confirmRedeem,
            titleVisibility: .visible
        ) {
            Button("Ödülü kullan") {
                redeemReward()
            }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("\(card.customerName) · \(card.program?.reward ?? "Ödül"). Kart 0 damgaya döner.")
        }
    }

    private var canAddStamp: Bool {
        guard let program = card.program else { return false }
        return program.requiredStamps > 0 && card.stampCount < program.requiredStamps
    }

    // MARK: - İşlemler

    private func addStamp() {
        do {
            try StampCardService.addStamp(to: card, by: member, context: context)
            NotificationService.shared.notifyCustomer(after: .stampAdded, card: card)

            guard let program = card.program else { return }

            if card.stampCount == program.requiredStamps {
                feedback = FeedbackMessage(
                    kind: .reward,
                    title: "Ödül kazanıldı 🎉",
                    detail: "\(card.customerName) artık \"\(program.reward)\" kullanabilir.",
                    actionTitle: "Geri al",
                    action: undoStamp
                )
            } else {
                feedback = FeedbackMessage(
                    kind: .success,
                    title: "Damga eklendi · \(card.stampCount)/\(program.requiredStamps)",
                    detail: StampDotsView.remainingText(filled: card.stampCount, total: program.requiredStamps),
                    actionTitle: "Geri al",
                    action: undoStamp
                )
            }
        } catch {
            showError(error)
        }
    }

    private func undoStamp() {
        do {
            try StampCardService.undoLastStamp(on: card, by: member, context: context)
            feedback = FeedbackMessage(kind: .info, title: "Damga geri alındı")
        } catch {
            showError(error)
        }
    }

    private func redeemReward() {
        do {
            try StampCardService.redeemReward(for: card, by: member, context: context)
            NotificationService.shared.notifyCustomer(after: .rewardRedeemed, card: card)
            feedback = FeedbackMessage(
                kind: .success,
                title: "Ödül kullanıldı",
                detail: "Kart sıfırlandı. Yeni damga eklenebilir."
            )
        } catch {
            showError(error)
        }
    }

    private func writeNFCTag() {
        nfc.write(
            code: card.cardCode,
            onWritten: {
                feedback = FeedbackMessage(kind: .success, title: "Etiket hazır", detail: "\(card.cardCode) NFC etikete yazıldı.")
            },
            onError: { message in
                feedback = FeedbackMessage(kind: .error, title: "Etikete yazılamadı", detail: message)
            }
        )
    }

    private func showError(_ error: Error) {
        feedback = FeedbackMessage(
            kind: .error,
            title: "İşlem yapılamadı",
            detail: error.localizedDescription
        )
    }

    // MARK: - Görünüm yardımcıları

    @ViewBuilder
    private func actionButton(
        title: String,
        systemImage: String,
        permission: CashierPermission,
        isPossible: Bool,
        action: @escaping () -> Void
    ) -> some View {
        if allowed(permission) {
            Button(action: action) {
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
}
