import SwiftUI
import SwiftData

/// Kasiyer müşterinin kartını QR, NFC veya elle girilen kodla bulur ve açar.
struct CashierFindCardView: View {
    let member: ShopMember?

    @Environment(\.modelContext) private var context

    @State private var code = ""
    @State private var showScanner = false
    @State private var pendingCode: String?
    @State private var foundCard: StampCard?
    @State private var errorMessage: String?
    @State private var nfcReader = NFCCardReader()

    init(member: ShopMember?) {
        self.member = member
    }

    var body: some View {
        List {
            Section {
                Button {
                    showScanner = true
                } label: {
                    Label("Kamerayla QR okut", systemImage: "qrcode.viewfinder")
                        .font(.headline)
                }

                if NFCCardReader.isAvailable {
                    Button {
                        readNFC()
                    } label: {
                        Label("NFC kart okut", systemImage: "wave.3.right.circle")
                            .font(.headline)
                    }
                } else {
                    Label("NFC bu cihazda kullanılamıyor", systemImage: "wave.3.right.circle")
                        .foregroundStyle(Color.damgioSecondary)
                }
            } footer: {
                Text("Müşteri, \"Sadakat Kartlarım\" ekranındaki QR kodu gösterir veya NFC kartını yaklaştırır.")
            }

            Section(title: "veya kart kodunu gir") {
                TextField("Ör. DMG-1001", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit { lookup(code) }

                Button("Kartı bul") {
                    lookup(code)
                }
                .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color.damgioRed)
                }
            }
        }
        .navigationTitle("Kart Bul")
        .sensoryFeedback(trigger: errorMessage) { _, new in
            new == nil ? nil : .error
        }
        .sheet(isPresented: $showScanner, onDismiss: {
            // Kartı, tarama ekranı tamamen kapandıktan sonra aç.
            if let pendingCode {
                lookup(pendingCode)
                self.pendingCode = nil
            }
        }) {
            QRScannerSheet { value in
                code = value
                pendingCode = value
            }
        }
        .navigationDestination(item: $foundCard) { card in
            CashierCardDetailView(card: card, member: member)
        }
    }

    private func readNFC() {
        errorMessage = nil

        nfcReader.begin { result in
            switch result {
            case .success(let value):
                code = value
                lookup(value)
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
    }

    private func lookup(_ input: String) {
        do {
            foundCard = try StampCardService.findCard(
                code: input,
                for: member,
                context: context
            )
            errorMessage = nil
        } catch {
            foundCard = nil
            errorMessage = error.localizedDescription
        }
    }
}
