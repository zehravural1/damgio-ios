import SwiftUI
import SwiftData

/// Müşterinin kart detayı: kasada okutulacak QR kod ve kendi işlem geçmişi.
struct CustomerCardDetailView: View {
    let card: StampCard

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

                    ProgressView(
                        value: Double(min(card.stampCount, program.requiredStamps)),
                        total: Double(max(program.requiredStamps, 1))
                    )

                    Label(
                        card.availableRewards > 0
                            ? "\(card.availableRewards) ödül hazır: \(program.reward)"
                            : "Ödül: \(program.reward)",
                        systemImage: "gift"
                    )
                    .foregroundStyle(card.availableRewards > 0 ? Color.green : Color.primary)
                }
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
    }
}
