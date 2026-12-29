import SwiftUI

/// Kasiyer: sunucudaki şubeler, kart arama, damga ve ödül (GET/POST /api/v1/desk/...).
/// Yetki, şube üyeliği, kendi kartına işlem ve soğuma süresi kuralları sunucuda uygulanır;
/// uygulama gelen hata kodunu kullanıcıya gösterir.
@MainActor
struct OnlineDeskView: View {
    @Environment(AuthStore.self) private var auth

    @State private var shops: [DeskShopDTO] = []
    @State private var selectedShopId: Int?
    @State private var query = ""
    @State private var results: [DeskCardDTO] = []
    @State private var openedCard: DeskCardDTO?
    @State private var showScanner = false
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var hasSearched = false

    var body: some View {
        List {
            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Color.damgioRed)
                }
            }

            Section(title: "Şube") {
                if shops.isEmpty {
                    Text("Yetkili olduğun aktif şube yok.")
                        .foregroundStyle(Color.damgioSecondary)
                } else {
                    Picker("Şube", selection: $selectedShopId) {
                        ForEach(shops) { shop in
                            Text(shop.name).tag(Optional(shop.id))
                        }
                    }
                }
            }

            Section {
                HStack {
                    TextField("Kart no, ad, e-posta veya telefon", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onSubmit { Task { await search() } }
                    if isSearching {
                        ProgressView()
                    } else {
                        Button("Ara") { Task { await search() } }
                            .disabled(selectedShopId == nil || query.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                Button {
                    showScanner = true
                } label: {
                    Label("Müşteri QR'ını okut", systemImage: "qrcode.viewfinder")
                }
                .disabled(selectedShopId == nil)
            } header: {
                SectionTitle("Kart bul")
            }

            if hasSearched {
                Section(title: "Sonuçlar") {
                    if results.isEmpty {
                        Text("Kart bulunamadı.").foregroundStyle(Color.damgioSecondary)
                    }
                    ForEach(results) { card in
                        Button {
                            openedCard = card
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(card.customerName).font(.headline)
                                    Text("No \(card.cardId) · \(card.programName)")
                                        .font(.caption)
                                        .foregroundStyle(Color.damgioSecondary)
                                }
                                Spacer()
                                Text("\(card.currentStamps)/\(card.requiredStamps)")
                                    .monospacedDigit()
                                if card.availableRewards > 0 {
                                    Image(systemName: "gift.fill").foregroundStyle(Color.damgioOrange)
                                }
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                }
            }
        }
        .navigationTitle("Kasa")
        .navigationDestination(item: $openedCard) { card in
            OnlineDeskCardView(card: card)
        }
        .sheet(isPresented: $showScanner) {
            ScanOrTypeSheet(
                title: "Müşteri kartı",
                hint: "Müşterinin uygulamasındaki QR'ı okut ya da kart numarasını yaz.",
                placeholder: "Kart numarası",
                accepts: { DamgioQR.cardId(from: $0) != nil },
                onSubmit: { text in
                    Task { await openScanned(text) }
                }
            )
        }
        .task { await loadShops() }
        .refreshable { await loadShops() }
    }

    private func loadShops() async {
        do {
            shops = try await auth.client.deskShops()
            if selectedShopId == nil || !shops.contains(where: { $0.id == selectedShopId }) {
                selectedShopId = shops.first?.id
            }
            errorMessage = nil
        } catch {
            errorMessage = auth.handle(error)
        }
    }

    private func search() async {
        guard let shopId = selectedShopId else { return }
        isSearching = true
        defer { isSearching = false }
        do {
            results = try await auth.client.deskSearch(shopId: shopId, query: query)
            hasSearched = true
            errorMessage = nil
        } catch {
            errorMessage = auth.handle(error)
        }
    }

    /// QR'dan kart numarasını çıkarır, aramayı yapar; tek sonuç varsa kartı doğrudan açar.
    private func openScanned(_ text: String) async {
        guard let cardId = DamgioQR.cardId(from: text) else {
            errorMessage = "Bu QR bir Damgio müşteri kartı değil."
            return
        }
        query = "\(cardId)"
        await search()
        if let match = results.first(where: { $0.cardId == cardId }) {
            openedCard = match
        } else if errorMessage == nil {
            errorMessage = "Kart \(cardId) bu şubede bulunamadı."
        }
    }
}

/// Kasiyer kart ekranı: damga ekle, ödül kullandır, geçmiş.
@MainActor
struct OnlineDeskCardView: View {
    @Environment(AuthStore.self) private var auth

    @State private var card: DeskCardDTO
    @State private var events: [APIStampEventDTO] = []
    @State private var cooldownEnds: Date? = nil
    @State private var isWorking = false
    @State private var feedback: FeedbackMessage?
    @State private var showRedeemConfirmation = false

    init(card: DeskCardDTO) {
        _card = State(initialValue: card)
        if card.remainingCooldownSeconds > 0 {
            _cooldownEnds = State(initialValue: Date().addingTimeInterval(TimeInterval(card.remainingCooldownSeconds)))
        }
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(card.customerName).font(.title2.bold())
                    Text([card.email, card.phoneNumber].compactMap { $0 }.joined(separator: " · "))
                        .font(.footnote)
                        .foregroundStyle(Color.damgioSecondary)
                    Text("Kart No \(card.cardId) · \(card.shopName)")
                        .font(.footnote)
                        .foregroundStyle(Color.damgioSecondary)
                }
            }

            Section(title: card.programName) {
                StampProgressView(
                    title: "Damga",
                    stampCount: card.currentStamps,
                    requiredStamps: card.requiredStamps
                )
                StampGridView(current: card.currentStamps, required: card.requiredStamps)
                    .padding(.vertical, 4)
                    .accessibilityHidden(true)
                LabeledContent("Toplam damga", value: "\(card.lifetimeStamps)")
                LabeledContent("Kullanılabilir ödül", value: "\(card.availableRewards)")
            }

            Section {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let remaining = remainingSeconds(at: context.date)
                    Button {
                        Task { await stamp() }
                    } label: {
                        HStack {
                            ActionLabel(title: remaining > 0 ? "Soğuma: \(remaining) sn" : "Damga ekle",
                                        systemImage: remaining > 0 ? "hourglass" : "seal.fill")
                            Spacer()
                            if isWorking { ProgressView() }
                        }
                    }
                    .disabled(isWorking || remaining > 0)
                }

                Button {
                    showRedeemConfirmation = true
                } label: {
                    ActionLabel(title: "Ödülü kullandır (\(card.rewardName))", systemImage: "gift.fill")
                }
                .disabled(isWorking || card.availableRewards == 0)
            } header: {
                SectionTitle("İşlemler")
            } footer: {
                Text("Kurallar sunucuda uygulanır: yalnızca üyesi olduğun şube, kendi kartına işlem yok, damgalar arası soğuma süresi.")
            }

            Section(title: "Son işlemler") {
                APIEventRows(events: events)
            }
        }
        .feedbackBanner($feedback)
        .confirmationDialog(
            "Ödül kullanılsın mı?",
            isPresented: $showRedeemConfirmation,
            titleVisibility: .visible
        ) {
            Button("Ödülü ver") { Task { await redeem() } }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("\(card.rewardName) verilecek. Bu işlem geri alınamaz.")
        }
        .navigationTitle("Kart \(card.cardId)")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadEvents() }
        .refreshable { await loadEvents() }
    }

    private func remainingSeconds(at date: Date) -> Int {
        guard let cooldownEnds else { return 0 }
        return max(0, Int(ceil(cooldownEnds.timeIntervalSince(date))))
    }

    private func stamp() async {
        await perform("Damga eklendi") { try await auth.client.deskStamp(shopId: card.shopId, cardId: card.cardId) }
    }

    private func redeem() async {
        await perform("Ödül kullanıldı") { try await auth.client.deskRedeem(shopId: card.shopId, cardId: card.cardId) }
    }

    private func perform(_ title: String, _ action: () async throws -> DeskActionResponse) async {
        isWorking = true
        defer { isWorking = false }
        do {
            let response = try await action()
            if let updated = response.card {
                card = updated
                cooldownEnds = updated.remainingCooldownSeconds > 0
                    ? Date().addingTimeInterval(TimeInterval(updated.remainingCooldownSeconds))
                    : nil
            }
            feedback = FeedbackMessage(
                style: response.rewardEarned ? .reward : .success,
                title: response.rewardEarned ? "Ödül kazanıldı 🎉" : title,
                detail: response.message
            )
            await loadEvents()
        } catch {
            if let message = auth.handle(error) {
                feedback = FeedbackMessage(style: .error, title: "İşlem yapılamadı", detail: message)
            }
        }
    }

    private func loadEvents() async {
        do {
            events = try await auth.client.deskEvents(shopId: card.shopId, cardId: card.cardId).items
        } catch {
            // Geçmiş yüklenemezse işlem ekranı yine kullanılabilir kalır.
        }
    }
}
