
import SwiftUI
import SwiftData

struct CashierStampView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \StampCard.customerName)
    private var cards: [StampCard]

    @State private var errorMessage = ""
    @State private var showError = false
    @State private var showScanner = false
    @State private var selectedCard: StampCard?

    // Damga ekleme onayı
    @State private var cardPendingStamp: StampCard?
    @State private var showStampConfirmation = false

    var body: some View {
        List {
            Section("QR İşlemleri") {
                Button {
                    showScanner = true
                } label: {
                    Label("QR ile Kart Bul", systemImage: "qrcode.viewfinder")
                        .font(.headline)
                }
            }

            if let card = selectedCard {
                Section("QR ile Bulunan Kart") {
                    Text(card.customerName)
                        .font(.headline)

                    if let program = card.program {
                        Text(program.name)
                            .font(.subheadline)

                        Text("Damga: \(card.stampCount)/\(program.requiredStamps)")
                        Text("Kullanılabilir ödül: \(card.availableRewards)")

                        Button("Bu karta damga ekle") {
                            cardPendingStamp = card
                            showStampConfirmation = true
                        }
                        .disabled(
                            program.requiredStamps <= 0 ||
                            card.stampCount >= program.requiredStamps
                        )
                    } else {
                        Text("Bu karta bağlı program bulunamadı.")
                            .foregroundStyle(.secondary)
                    }

                    Button("Seçimi temizle", role: .cancel) {
                        selectedCard = nil
                    }
                }
            }

            Section {
                NavigationLink {
                    StampEventHistoryView()
                } label: {
                    Label(
                        "İşlem Geçmişi",
                        systemImage: "clock.arrow.circlepath"
                    )
                    .font(.headline)
                }
            }

            Section("Tüm Müşteri Kartları") {
                if cards.isEmpty {
                    ContentUnavailableView(
                        "Müşteri kartı bulunamadı",
                        systemImage: "person.crop.rectangle"
                    )
                }

                ForEach(cards) { card in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(card.customerName)
                            .font(.headline)

                        if let program = card.program {
                            Text(program.name)
                                .font(.subheadline)

                            Text("Damga: \(card.stampCount)/\(program.requiredStamps)")
                                .font(.subheadline)

                            Text("Kullanılabilir ödül: \(card.availableRewards)")
                                .font(.subheadline)

                            Button("Damga ekle") {
                                cardPendingStamp = card
                                showStampConfirmation = true
                            }
                            .disabled(
                                program.requiredStamps <= 0 ||
                                card.stampCount >= program.requiredStamps
                            )

                            Button("Ödülü kullan") {
                                do {
                                    try StampCardService.redeemReward(
                                        for: card,
                                        context: modelContext
                                    )
                                } catch {
                                    showErrorMessage(error)
                                }
                            }
                            .disabled(card.availableRewards <= 0)
                            .tint(.green)
                        } else {
                            Text("Bu karta bağlı program bulunamadı.")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
        .navigationTitle("Kasiyer Paneli")
        .sheet(isPresented: $showScanner) {
            NavigationStack {
                QRScannerView { scannedValue in
                    findCard(from: scannedValue)
                }
                .ignoresSafeArea()
                .navigationTitle("QR Kod Tara")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Kapat") {
                            showScanner = false
                        }
                    }
                }
            }
        }
        .alert("İşlem yapılamadı", isPresented: $showError) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .confirmationDialog(
            "Damga ekleme onayı",
            isPresented: $showStampConfirmation,
            titleVisibility: .visible
        ) {
            Button("Damgayı ekle") {
                if let card = cardPendingStamp {
                    addStamp(to: card)
                }

                cardPendingStamp = nil
            }

            Button("Vazgeç", role: .cancel) {
                cardPendingStamp = nil
            }
        } message: {
            if let card = cardPendingStamp {
                Text("\(card.customerName) adlı müşterinin kartına bir damga eklenecek. Onaylıyor musunuz?")
            }
        }
    }

    private func findCard(from value: String) {
        guard let scannedID = UUID(uuidString: value) else {
            errorMessage = "QR kod geçerli bir kart kimliği içermiyor."
            showError = true
            showScanner = false
            return
        }

        guard let foundCard = cards.first(where: {
            $0.cardID == scannedID
        }) else {
            errorMessage = "Bu QR kodla eşleşen müşteri kartı bulunamadı."
            showError = true
            showScanner = false
            return
        }

        selectedCard = foundCard
        showScanner = false
    }

    private func addStamp(to card: StampCard) {
        do {
            try StampCardService.addStamp(
                to: card,
                context: modelContext
            )
        } catch {
            showErrorMessage(error)
        }
    }

    private func showErrorMessage(_ error: Error) {
        errorMessage = error.localizedDescription
        showError = true
    }
}