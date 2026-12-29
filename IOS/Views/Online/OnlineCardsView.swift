import SwiftUI

/// Müşteri: sunucudaki kartlarım (GET /api/v1/me/cards).
/// İşletmenin tokmak QR'ını okutarak damga alınabilir (POST /api/v1/tap).
@MainActor
struct OnlineCardsView: View {
    @Environment(AuthStore.self) private var auth

    @State private var cards: [CustomerCardDTO] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showScanner = false
    @State private var feedback: FeedbackMessage?

    var body: some View {
        List {
            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "wifi.exclamationmark")
                        .foregroundStyle(Color.damgioRed)
                    Button("Tekrar dene") { Task { await load() } }
                }
            }

            Section {
                Button {
                    showScanner = true
                } label: {
                    Label("QR okutup damga al", systemImage: "qrcode.viewfinder")
                        .font(.headline)
                }
            }

            if cards.isEmpty && !isLoading && errorMessage == nil {
                ContentUnavailableView(
                    "Henüz kartın yok",
                    systemImage: "rectangle.stack.badge.plus",
                    description: Text("Kafedeki QR'ı okutunca kartın otomatik oluşur.")
                )
            }

            ForEach(cards) { card in
                NavigationLink(value: card) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(card.shopName).font(.headline)
                        StampProgressView(
                            title: card.programName,
                            stampCount: card.currentStamps,
                            requiredStamps: card.requiredStamps
                        )
                        Label(card.rewardName, systemImage: "gift")
                            .font(.caption)
                            .foregroundStyle(Color.damgioSecondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .overlay {
            if isLoading && cards.isEmpty { ProgressView() }
        }
        .feedbackBanner($feedback)
        .navigationTitle("Kartlarım")
        .navigationDestination(for: CustomerCardDTO.self) { card in
            OnlineCardDetailView(card: card)
        }
        .sheet(isPresented: $showScanner) {
            ScanOrTypeSheet(
                title: "Damga al",
                hint: "Kasadaki Damgio QR'ını okut. Simülatörde tokmak adresini yapıştır.",
                placeholder: "http://…/s/kadikoy-damgio-cafe/tap?k=…",
                accepts: { DamgioQR.tapTarget(from: $0) != nil },
                onSubmit: { text in Task { await tap(text) } }
            )
        }
        .refreshable { await load() }
        .task { await load() }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            cards = try await auth.client.myCards()
            errorMessage = nil
        } catch {
            errorMessage = auth.handle(error)
        }
    }

    private func tap(_ text: String) async {
        guard let target = DamgioQR.tapTarget(from: text) else {
            feedback = FeedbackMessage(style: .error, title: "QR tanınmadı", detail: "Bu bir Damgio işletme QR'ı değil.")
            return
        }
        do {
            let result = try await auth.client.tap(slug: target.slug, key: target.key)
            feedback = FeedbackMessage(
                style: result.rewardEarned ? .reward : .success,
                title: result.rewardEarned ? "Ödül kazandın 🎉" : "Damga alındı",
                detail: result.message
            )
            await load()
        } catch {
            if let message = auth.handle(error) {
                feedback = FeedbackMessage(style: .error, title: "Damga alınamadı", detail: message)
            }
        }
    }
}

/// Müşteri kart detayı: kasada okutulacak QR, damga ızgarası ve sunucudaki geçmiş.
@MainActor
struct OnlineCardDetailView: View {
    @Environment(AuthStore.self) private var auth
    @State private var card: CustomerCardDTO
    @State private var history: StampEventPageDTO?
    @State private var errorMessage: String?

    init(card: CustomerCardDTO) {
        _card = State(initialValue: card)
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 12) {
                    if let image = QRCodeGenerator.image(for: card.qrPayload) {
                        Image(uiImage: image)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 200, height: 200)
                            .accessibilityLabel("Kart QR kodu, numara \(card.cardId)")
                    }
                    Text("Kart No: \(card.cardId)")
                        .font(.title3.monospaced().bold())
                    Text("Kasada bu QR kodu göster.")
                        .font(.caption)
                        .foregroundStyle(Color.damgioSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section(title: card.programName) {
                StampProgressView(
                    title: "Damgaların",
                    stampCount: card.currentStamps,
                    requiredStamps: card.requiredStamps
                )
                StampGridView(current: card.currentStamps, required: card.requiredStamps)
                    .padding(.vertical, 4)
                    .accessibilityHidden(true)
                if let rewards = history?.availableRewards, rewards > 0 {
                    Label("\(rewards) ödül hazır: \(card.rewardName)", systemImage: "gift.fill")
                        .foregroundStyle(Color.damgioGreen)
                }
                LabeledContent("Ödül", value: card.rewardName)
                LabeledContent("Toplam damga", value: "\(card.lifetimeStamps)")
                if !card.canStampNow {
                    Label("Soğuma süresi aktif, bir sonraki damga için biraz bekle.", systemImage: "hourglass")
                        .font(.footnote)
                        .foregroundStyle(Color.damgioOrange)
                }
            }

            Section(title: "Geçmişim") {
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(Color.damgioRed)
                } else if let history {
                    APIEventRows(events: history.items)
                } else {
                    ProgressView()
                }
            }
        }
        .navigationTitle(card.shopName)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await load() }
        .task { await load() }
    }

    private func load() async {
        do {
            // Kasiyerin az önce eklediği damga da görünsün diye kart da yenilenir.
            let cards = try await auth.client.myCards()
            if let updated = cards.first(where: { $0.cardId == card.cardId }) {
                card = updated
            }
            history = try await auth.client.myCardEvents(cardId: card.cardId)
            errorMessage = nil
        } catch {
            errorMessage = auth.handle(error)
        }
    }
}
