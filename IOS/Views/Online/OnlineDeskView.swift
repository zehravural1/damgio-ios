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
                        .foregroundStyle(.red)
                }
            }

            Section("Şube") {
                if shops.isEmpty {
                    Text("Yetkili olduğun aktif şube yok.")
                        .foregroundStyle(.secondary)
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
                Text("Kart bul")
            }

            if hasSearched {
                Section("Sonuçlar") {
                    if results.isEmpty {
                        Text("Kart bulunamadı.").foregroundStyle(.secondary)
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
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(card.currentStamps)/\(card.requiredStamps)")
                                    .monospacedDigit()
                                if card.availableRewards > 0 {
                                    Image(systemName: "gift.fill").foregroundStyle(.orange)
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
    @State private var toast: (text: String, warning: Bool)?
    @State private var successTick = 0
    @State private var warningTick = 0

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
                        .foregroundStyle(.secondary)
                    Text("Kart No \(card.cardId) · \(card.shopName)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section(card.programName) {
                StampGridView(current: card.currentStamps, required: card.requiredStamps)
                    .padding(.vertical, 4)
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
                            Label(remaining > 0 ? "Soğuma: \(remaining) sn" : "Damga ekle",
                                  systemImage: remaining > 0 ? "hourglass" : "seal.fill")
                            Spacer()
                            if isWorking { ProgressView() }
                        }
                    }
                    .disabled(isWorking || remaining > 0)
                }

                Button {
                    Task { await redeem() }
                } label: {
                    Label("Ödülü kullandır (\(card.rewardName))", systemImage: "gift.fill")
                }
                .disabled(isWorking || card.availableRewards == 0)
            } header: {
                Text("İşlemler")
            } footer: {
                Text("Kurallar sunucuda uygulanır: yalnızca üyesi olduğun şube, kendi kartına işlem yok, damgalar arası soğuma süresi.")
            }

            Section("Son işlemler") {
                APIEventRows(events: events)
            }
        }
        .overlay(alignment: .top) {
            if let toast {
                ToastBanner(text: toast.text, isWarning: toast.warning)
            }
        }
        .navigationTitle("Kart \(card.cardId)")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadEvents() }
        .refreshable { await loadEvents() }
        .sensoryFeedback(.success, trigger: successTick)
        .sensoryFeedback(.warning, trigger: warningTick)
        .animation(.easeInOut, value: toast?.text)
    }

    private func remainingSeconds(at date: Date) -> Int {
        guard let cooldownEnds else { return 0 }
        return max(0, Int(ceil(cooldownEnds.timeIntervalSince(date))))
    }

    private func stamp() async {
        await perform { try await auth.client.deskStamp(shopId: card.shopId, cardId: card.cardId) }
    }

    private func redeem() async {
        await perform { try await auth.client.deskRedeem(shopId: card.shopId, cardId: card.cardId) }
    }

    private func perform(_ action: () async throws -> DeskActionResponse) async {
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
            successTick += 1
            show(response.rewardEarned ? "🎉 \(response.message)" : response.message, warning: false)
            await loadEvents()
        } catch {
            warningTick += 1
            show(auth.handle(error), warning: true)
        }
    }

    private func loadEvents() async {
        do {
            events = try await auth.client.deskEvents(shopId: card.shopId, cardId: card.cardId).items
        } catch {
            // Geçmiş yüklenemezse işlem ekranı yine kullanılabilir kalır.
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
