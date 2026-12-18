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
    @State private var toast: (text: String, warning: Bool)?
    @State private var successTick = 0
    @State private var rewardTick = 0

    var body: some View {
        List {
            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "wifi.exclamationmark")
                        .foregroundStyle(.red)
                    Button("Tekrar dene") { Task { await load() } }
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
                        HStack {
                            Text(card.shopName).font(.headline)
                            Spacer()
                            Text("\(card.currentStamps)/\(card.requiredStamps)")
                                .font(.subheadline.monospacedDigit().bold())
                        }
                        Text(card.programName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        ProgressView(
                            value: Double(card.currentStamps),
                            total: Double(max(card.requiredStamps, 1))
                        )
                        Label(card.rewardName, systemImage: "gift")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .overlay {
            if isLoading && cards.isEmpty { ProgressView() }
        }
        .overlay(alignment: .top) {
            if let toast {
                ToastBanner(text: toast.text, isWarning: toast.warning)
            }
        }
        .navigationTitle("Kartlarım")
        .navigationDestination(for: CustomerCardDTO.self) { card in
            OnlineCardDetailView(card: card)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showScanner = true
                } label: {
                    Label("Damga al", systemImage: "qrcode.viewfinder")
                }
            }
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
        .sensoryFeedback(.success, trigger: successTick)
        .sensoryFeedback(.impact(weight: .heavy), trigger: rewardTick)
        .animation(.easeInOut, value: toast?.text)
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
            show("Bu bir Damgio işletme QR'ı değil.", warning: true)
            return
        }
        do {
            let result = try await auth.client.tap(slug: target.slug, key: target.key)
            if result.rewardEarned { rewardTick += 1 } else { successTick += 1 }
            show(result.message, warning: false)
            await load()
        } catch {
            show(auth.handle(error), warning: true)
        }
    }

    private func show(_ text: String, warning: Bool) {
        toast = (text, warning)
        Task {
            try? await Task.sleep(for: .seconds(3))
            if toast?.text == text { toast = nil }
        }
    }
}

/// Müşteri kart detayı: kasada okutulacak QR, damga ızgarası ve sunucudaki geçmiş.
@MainActor
struct OnlineCardDetailView: View {
    @Environment(AuthStore.self) private var auth
    let card: CustomerCardDTO

    @State private var events: [APIStampEventDTO] = []
    @State private var errorMessage: String?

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
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section(card.programName) {
                StampGridView(current: card.currentStamps, required: card.requiredStamps)
                    .padding(.vertical, 4)
                LabeledContent("Ödül", value: card.rewardName)
                LabeledContent("Toplam damga", value: "\(card.lifetimeStamps)")
                if !card.canStampNow {
                    Label("Soğuma süresi aktif, bir sonraki damga için biraz bekle.", systemImage: "hourglass")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
            }

            Section("Geçmişim") {
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                } else {
                    APIEventRows(events: events)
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
            events = try await auth.client.myCardEvents(cardId: card.cardId).items
            errorMessage = nil
        } catch {
            errorMessage = auth.handle(error)
        }
    }
}
