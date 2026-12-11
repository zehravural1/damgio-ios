import SwiftUI
import SwiftData
import UserNotifications

/// Müşterinin kart detayı: kasada okutulacak QR kod ve kendi işlem geçmişi.
/// Hafta 7: damga yuvaları, "Ödüle X damga kaldı", bildirim izni bölümü.
struct CustomerCardDetailView: View {
    let card: StampCard

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined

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
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            if let program = card.program {
                Section("Damga durumu") {
                    HStack {
                        Text(program.name)
                        Spacer()
                        Text("\(card.stampCount)/\(program.requiredStamps)")
                            .fontWeight(.semibold)
                    }

                    StampDotsView(filled: card.stampCount, total: program.requiredStamps)
                        .padding(.vertical, 6)

                    Text(StampDotsView.remainingText(filled: card.stampCount, total: program.requiredStamps))
                        .font(.subheadline)
                        .foregroundStyle(card.availableRewards > 0 ? Color.green : Color.secondary)

                    Label(
                        card.availableRewards > 0
                            ? "\(card.availableRewards) ödül hazır: \(program.reward)"
                            : "Ödül: \(program.reward)",
                        systemImage: "gift"
                    )
                    .foregroundStyle(card.availableRewards > 0 ? Color.green : Color.primary)
                }
            }

            Section {
                notificationRow
            } header: {
                Text("Bildirimler")
            } footer: {
                Text("Damga eklendiğinde, ödüle 1 damga kaldığında ve ödül kazandığında haber verilir.")
            }

            Section("Geçmişim") {
                if card.events.isEmpty {
                    Text("Henüz işlem yok.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(card.sortedEvents) { event in
                        StampEventRow(event: event, showCustomer: false)
                    }
                }
            }
        }
        .navigationTitle("Kartım")
        .task(id: scenePhase) {
            notificationStatus = await NotificationService.shared.authorizationStatus()
        }
    }

    @ViewBuilder
    private var notificationRow: some View {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral:
            Label("Bildirimler açık", systemImage: "bell.badge.fill")
                .foregroundStyle(.green)

        case .denied:
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            } label: {
                Label("Bildirimler kapalı — Ayarlar'dan aç", systemImage: "bell.slash")
            }

        case .notDetermined:
            Button {
                Task {
                    await NotificationService.shared.requestAuthorization()
                    notificationStatus = await NotificationService.shared.authorizationStatus()
                }
            } label: {
                Label("Bildirimleri aç", systemImage: "bell")
            }

        @unknown default:
            EmptyView()
        }
    }
}
