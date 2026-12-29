import SwiftUI

/// Yönetici ana ekranı. İşletme ve program düzenleme uçları API'de olmadığı için
/// bu işlemler web panelinde yapılır; burada kasa ve kart takibi vardır.
@MainActor
struct OnlineAdminView: View {
    var body: some View {
        List {
            Section {
                NavigationLink {
                    OnlineAdminCardsView()
                } label: {
                    Label("Tüm Kartlar", systemImage: "rectangle.stack")
                }

                NavigationLink {
                    OnlineDeskView()
                } label: {
                    Label("Kasa", systemImage: "qrcode.viewfinder")
                }
            } footer: {
                Text("İşletme, program ve kullanıcı yönetimi web panelinden yapılır.")
            }
        }
        .navigationTitle("Yönetim")
    }
}

/// Yönetici: bütün işletmelerdeki müşteri kartları (GET /api/v1/stampcards).
@MainActor
struct OnlineAdminCardsView: View {
    @Environment(AuthStore.self) private var auth

    @State private var cards: [AdminCardDTO] = []
    @State private var searchText = ""
    @State private var hasLoaded = false
    @State private var errorMessage: String?

    private var filtered: [AdminCardDTO] {
        let text = searchText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return cards }
        return cards.filter {
            $0.customerName.localizedCaseInsensitiveContains(text)
                || $0.shopName.localizedCaseInsensitiveContains(text)
                || ($0.userEmail ?? "").localizedCaseInsensitiveContains(text)
        }
    }

    var body: some View {
        List {
            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "wifi.exclamationmark")
                        .foregroundStyle(Color.damgioRed)
                    Button("Tekrar dene") { Task { await load() } }
                }
            }

            if hasLoaded {
                Section(title: "Özet") {
                    LabeledContent("Kart", value: "\(cards.count)")
                    LabeledContent("Toplam damga", value: "\(cards.reduce(0) { $0 + $1.lifetimeStamps })")
                }

                Section(title: "Kartlar") {
                    if filtered.isEmpty {
                        Text("Kart bulunamadı.")
                            .foregroundStyle(Color.damgioSecondary)
                    }

                    ForEach(filtered) { card in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(card.customerName)
                                .font(.headline)
                            Text("No \(card.id) · \(card.shopName)")
                                .font(.caption)
                                .foregroundStyle(Color.damgioSecondary)
                            StampProgressView(
                                title: card.programName,
                                stampCount: card.currentStamps,
                                requiredStamps: card.requiredStamps
                            )
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .overlay {
            if !hasLoaded && errorMessage == nil { ProgressView() }
        }
        .navigationTitle("Tüm Kartlar")
        .searchable(text: $searchText, prompt: "Ad, e-posta veya işletme")
        .refreshable { await load() }
        .task { await load() }
    }

    private func load() async {
        do {
            cards = try await auth.client.allCards()
            hasLoaded = true
            errorMessage = nil
        } catch {
            errorMessage = auth.handle(error)
        }
    }
}
