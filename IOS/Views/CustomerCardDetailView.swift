import SwiftUI
import SwiftData

/// Müşterinin kart detayı: QR kod, bildirim ayarı ve kendi işlem geçmişi.
struct CustomerCardDetailView: View {
    let card: StampCard

    @AppStorage(NotificationService.enabledKey) private var notificationsEnabled = false
    @State private var isPermissionDenied = false
    @State private var showFullScreenQR = false
    @State private var feedback: FeedbackMessage?

    var body: some View {
        List {
            Section {
                VStack(spacing: 12) {
                    Text(card.program?.shop?.name ?? "İşletme")
                        .font(.headline)

                    if let image = QRCodeGenerator.image(for: "damgio://card/\(card.cardCode)") {
                        Image(uiImage: image)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 220, height: 220)
                            .accessibilityLabel("Kart QR kodu, \(card.cardCode)")
                    }

                    Text(card.cardCode)
                        .font(.title3.monospaced().bold())
                        .textSelection(.enabled)

                    Text("Kasada bu QR kodu göster.")
                        .font(.caption)
                        .foregroundStyle(Color.damgioSecondary)

                    Button {
                        showFullScreenQR = true
                    } label: {
                        Label {
                            Text("QR'ı büyüt")
                        } icon: {
                            // Liste, simgeyi düğme zeminiyle aynı renge boyuyordu.
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .foregroundStyle(.white)
                        }
                    }
                    .damgioProminent()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            if let program = card.program {
                Section(title: "Damga durumu") {
                    StampProgressView(
                        title: program.name,
                        stampCount: card.stampCount,
                        requiredStamps: program.requiredStamps
                    )

                    Label(
                        card.availableRewards > 0
                            ? "\(card.availableRewards) ödül hazır: \(program.reward)"
                            : "Ödül: \(program.reward)",
                        systemImage: "gift"
                    )
                    .foregroundStyle(card.availableRewards > 0 ? Color.damgioGreen : Color.primary)
                }
            }

            Section {
                Toggle("Damga ve ödül bildirimleri", isOn: $notificationsEnabled)
            } footer: {
                if isPermissionDenied {
                    Text("Bildirim izni kapalı. Ayarlar → Damgio → Bildirimler bölümünden açabilirsin.")
                }
            }

            Section(title: "Geçmişim") {
                if card.events.isEmpty {
                    Text("Henüz işlem yok.")
                        .foregroundStyle(Color.damgioSecondary)
                } else {
                    ForEach(card.sortedEvents) { event in
                        StampEventRow(event: event, showCustomer: false)
                    }
                }
            }
        }
        .navigationTitle("Kartım")
        .feedbackBanner($feedback)
        .fullScreenCover(isPresented: $showFullScreenQR) {
            QRFullScreenView(card: card)
        }
        .onChange(of: notificationsEnabled) { _, isOn in
            if isOn {
                askForPermission()
            }
        }
        .onAppear(perform: showNewStamps)
    }

    private func askForPermission() {
        Task {
            let granted = await NotificationService.requestPermission()
            isPermissionDenied = !granted
            if !granted {
                notificationsEnabled = false
            }
        }
    }

    /// Müşteri kartına son baktığından beri eklenen damgaları haber verir.
    private func showNewStamps() {
        let key = "lastSeen-\(card.cardCode)"
        let lastSeen = UserDefaults.standard.object(forKey: key) as? Date
        UserDefaults.standard.set(Date.now, forKey: key)

        guard let lastSeen else { return }

        let count = card.events.filter {
            $0.type == .stampAdded && $0.createdAt > lastSeen
        }.count

        guard count > 0 else { return }

        feedback = FeedbackMessage(
            style: card.availableRewards > 0 ? .reward : .success,
            title: "\(count) yeni damga",
            detail: "Karta son bakışından beri eklendi."
        )
    }
}
