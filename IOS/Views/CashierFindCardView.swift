import SwiftUI
import SwiftData

/// Kasiyer müşterinin QR kodunu okutur (veya kodu elle girer) ve kartı açar.
struct CashierFindCardView: View {
    let member: ShopMember?

    @Environment(\.modelContext) private var context

    @State private var code = ""
    @State private var showScanner = false
    @State private var scannerError: String?
    @State private var pendingCode: String?
    @State private var foundCard: StampCard?
    @State private var errorMessage: String?

    init(member: ShopMember?) {
        self.member = member
    }

    var body: some View {
        List {
            Section {
                Button {
                    scannerError = nil
                    showScanner = true
                } label: {
                    Label("Kamerayla QR okut", systemImage: "qrcode.viewfinder")
                        .font(.headline)
                }
            } footer: {
                Text("Müşteri, \"Sadakat Kartlarım\" ekranındaki QR kodu gösterir.")
            }

            Section("veya kart kodunu gir") {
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
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("QR ile Kart Bul")
        .sheet(isPresented: $showScanner, onDismiss: {
            // Kartı, tarama ekranı tamamen kapandıktan sonra aç.
            if let pendingCode {
                lookup(pendingCode)
                self.pendingCode = nil
            }
        }) {
            NavigationStack {
                ZStack(alignment: .bottom) {
                    QRScannerView(
                        onCode: { value in
                            code = StampCard.normalizeCode(value)
                            pendingCode = value
                            showScanner = false
                        },
                        onError: { message in
                            scannerError = message
                        }
                    )
                    .ignoresSafeArea()

                    if let scannerError {
                        Text(scannerError)
                            .font(.callout)
                            .padding()
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            .padding()
                    }
                }
                .navigationTitle("QR Okut")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Kapat") {
                            showScanner = false
                        }
                    }
                }
            }
        }
        .navigationDestination(item: $foundCard) { card in
            CashierCardDetailView(card: card, member: member)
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
