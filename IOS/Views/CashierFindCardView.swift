import SwiftUI
import SwiftData

/// Kasiyer müşterinin kartını bulur: QR okutur, NFC etiketi okutur veya kodu elle girer.
/// Hafta 7: NFC okuma, fener, Damgio dışı QR uyarısı, son okutulan kartlar, kamera izni için Ayarlar kısayolu.
struct CashierFindCardView: View {
    let member: ShopMember?

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL

    @Query private var allCards: [StampCard]

    /// Son okutulan kart kodları, virgülle ayrılmış (en yeni başta, en fazla 3).
    @AppStorage("recentCardCodes") private var recentCodesRaw = ""

    @State private var code = ""
    @State private var showScanner = false
    @State private var scannerError: String?
    @State private var invalidQRMessage: String?
    @State private var torchOn = false
    @State private var pendingCode: String?
    @State private var foundCard: StampCard?
    @State private var errorMessage: String?
    @State private var nfc = NFCCardService()
    @State private var feedback: FeedbackMessage?

    init(member: ShopMember?) {
        self.member = member
    }

    private var recentCodes: [String] {
        recentCodesRaw
            .split(separator: ",")
            .map(String.init)
            .filter { !$0.isEmpty }
    }

    var body: some View {
        List {
            Section {
                Button {
                    scannerError = nil
                    invalidQRMessage = nil
                    torchOn = false
                    showScanner = true
                } label: {
                    Label("Kamerayla QR okut", systemImage: "qrcode.viewfinder")
                        .font(.headline)
                }

                if NFCCardService.isAvailable {
                    Button {
                        startNFC()
                    } label: {
                        Label("NFC etiketi okut", systemImage: "wave.3.right")
                            .font(.headline)
                    }
                } else {
                    Label("NFC etiketi okut", systemImage: "wave.3.right")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Kart okut")
            } footer: {
                Text(NFCCardService.isAvailable
                     ? "Müşteri QR kodunu gösterir ya da Damgio etiketini iPhone'un üst kısmına yaklaştırır."
                     : "Müşteri, \"Sadakat Kartlarım\" ekranındaki QR kodu gösterir. Bu cihazda NFC yok (ör. Simülatör).")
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

            if !recentCodes.isEmpty {
                Section("Son okutulanlar") {
                    ForEach(recentCodes, id: \.self) { recent in
                        Button {
                            lookup(recent)
                        } label: {
                            HStack {
                                Label(customerName(for: recent) ?? "Kart", systemImage: "clock.arrow.circlepath")
                                Spacer()
                                Text(recent)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Kart Bul")
        .feedbackBanner($feedback)
        .sensoryFeedback(.error, trigger: errorMessage) { _, newValue in
            newValue != nil
        }
        .sheet(isPresented: $showScanner, onDismiss: {
            torchOn = false
            // Kartı, tarama ekranı tamamen kapandıktan sonra aç.
            if let pendingCode {
                lookup(pendingCode)
                self.pendingCode = nil
            }
        }) {
            scannerSheet
        }
        .navigationDestination(item: $foundCard) { card in
            CashierCardDetailView(card: card, member: member)
        }
    }

    // MARK: - QR tarama sayfası

    private var scannerSheet: some View {
        NavigationStack {
            ZStack {
                QRScannerView(
                    onCode: { value in
                        code = StampCard.normalizeCode(value)
                        pendingCode = value
                        showScanner = false
                    },
                    onError: { message in
                        scannerError = message
                    },
                    onInvalid: { _ in
                        invalidQRMessage = "Bu QR bir Damgio kartı değil. Müşterinin kart QR'ını okut."
                    },
                    torchOn: torchOn
                )
                .ignoresSafeArea()

                ScannerFrame()
                    .frame(width: 240, height: 240)
                    .accessibilityHidden(true)

                VStack(spacing: 10) {
                    Spacer()

                    if let invalidQRMessage {
                        Label(invalidQRMessage, systemImage: "xmark.octagon.fill")
                            .font(.callout)
                            .padding()
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .task(id: invalidQRMessage) {
                                try? await Task.sleep(for: .seconds(2.5))
                                self.invalidQRMessage = nil
                            }
                    }

                    if let scannerError {
                        VStack(spacing: 10) {
                            Text(scannerError)
                                .font(.callout)
                                .multilineTextAlignment(.center)

                            if scannerError.contains("izin") {
                                Button("Ayarları aç") {
                                    if let url = URL(string: UIApplication.openSettingsURLString) {
                                        openURL(url)
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text("Kart QR'ını çerçevenin içine getir")
                            .font(.callout)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.black.opacity(0.45), in: Capsule())
                    }
                }
                .padding()
                .animation(.easeInOut, value: invalidQRMessage)
            }
            .navigationTitle("QR Okut")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") {
                        showScanner = false
                    }
                }

                if QRScannerView.hasTorch {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            torchOn.toggle()
                        } label: {
                            Image(systemName: torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                        }
                        .accessibilityLabel(torchOn ? "Feneri kapat" : "Feneri aç")
                    }
                }
            }
        }
    }

    // MARK: - İşlemler

    private func startNFC() {
        errorMessage = nil

        nfc.read(
            onCode: { value in
                code = value
                lookup(value)
            },
            onError: { message in
                feedback = FeedbackMessage(kind: .error, title: "NFC okunamadı", detail: message)
            }
        )
    }

    private func lookup(_ input: String) {
        do {
            let card = try StampCardService.findCard(
                code: input,
                for: member,
                context: context
            )
            errorMessage = nil
            remember(card.cardCode)
            foundCard = card
        } catch {
            foundCard = nil
            errorMessage = error.localizedDescription
        }
    }

    private func remember(_ cardCode: String) {
        let updated = [cardCode] + recentCodes.filter { $0 != cardCode }
        recentCodesRaw = updated.prefix(3).joined(separator: ",")
    }

    private func customerName(for cardCode: String) -> String? {
        allCards.first { $0.cardCode == cardCode }?.customerName
    }
}

/// Kamera görüntüsünün üstünde köşeli tarama çerçevesi.
private struct ScannerFrame: View {
    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let corner: CGFloat = 36

            Path { path in
                // Sol üst
                path.move(to: CGPoint(x: 0, y: corner))
                path.addLine(to: .zero)
                path.addLine(to: CGPoint(x: corner, y: 0))
                // Sağ üst
                path.move(to: CGPoint(x: size.width - corner, y: 0))
                path.addLine(to: CGPoint(x: size.width, y: 0))
                path.addLine(to: CGPoint(x: size.width, y: corner))
                // Sağ alt
                path.move(to: CGPoint(x: size.width, y: size.height - corner))
                path.addLine(to: CGPoint(x: size.width, y: size.height))
                path.addLine(to: CGPoint(x: size.width - corner, y: size.height))
                // Sol alt
                path.move(to: CGPoint(x: corner, y: size.height))
                path.addLine(to: CGPoint(x: 0, y: size.height))
                path.addLine(to: CGPoint(x: 0, y: size.height - corner))
            }
            .stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
        }
    }
}
