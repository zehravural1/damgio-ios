import SwiftUI

/// Damga ızgarası: dolu daireler kazanılan damgaları, son daire ödülü gösterir.
struct StampGridView: View {
    let current: Int
    let required: Int

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(0..<max(required, 1), id: \.self) { index in
                let filled = index < current
                let isReward = index == required - 1
                ZStack {
                    Circle()
                        .fill(filled ? Color.damgioBrand : Color.secondary.opacity(0.15))
                    Image(systemName: isReward ? "gift.fill" : "seal.fill")
                        .font(.caption)
                        .foregroundStyle(filled ? Color(uiColor: .systemBackground) : Color.damgioSecondary)
                }
                .frame(height: 40)
                .animation(.spring(duration: 0.35), value: filled)
            }
        }
        // Daireler sabit boyda; içindeki simge taşmasın. Sayı ayrıca metin olarak yazılır.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Damga")
        .accessibilityValue("\(current)/\(required) damga")
    }
}

/// API'den gelen işlem geçmişi satırları (müşteri ve kasiyer ekranları ortak kullanır).
struct APIEventRows: View {
    let events: [APIStampEventDTO]

    var body: some View {
        if events.isEmpty {
            Text("Henüz işlem yok.")
                .foregroundStyle(Color.damgioSecondary)
        } else {
            ForEach(events) { event in
                AdaptiveRow {
                    Image(systemName: event.systemImage)
                        .foregroundStyle(event.type == "Stamp" ? Color.damgioBrand : Color.damgioOrange)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.typeLabel.isEmpty ? event.type : event.typeLabel)
                            .font(.subheadline.weight(.semibold))
                        if !event.detailText.isEmpty {
                            Text(event.detailText)
                                .font(.caption)
                                .foregroundStyle(Color.damgioSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                    Text(event.createdAt, format: .dateTime.day().month().hour().minute())
                        .font(.caption)
                        .foregroundStyle(Color.damgioSecondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Kamerayla QR okutma + simülatör için elle giriş alanı.
struct ScanOrTypeSheet: View {
    let title: String
    let hint: String
    let placeholder: String
    /// Kamerada hangi QR'ların kabul edileceği (diğerleri uyarıyla reddedilir).
    var accepts: (String) -> Bool = { _ in true }
    var onSubmit: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var manualText = ""
    @State private var cameraError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ZStack {
                        QRScannerView(
                            onCode: { code in
                                guard accepts(code) else {
                                    cameraError = "Bu QR burada kullanılamaz. Doğru kodu okut."
                                    return false
                                }
                                submit(code)
                                return true
                            },
                            onError: { cameraError = $0 }
                        )
                        .accessibilityHidden(true)
                        if let cameraError {
                            Text(cameraError)
                                .font(.footnote)
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .padding()
                        }
                    }
                    .frame(height: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    Text(hint)
                        .font(.footnote)
                        .foregroundStyle(Color.damgioSecondary)
                        .multilineTextAlignment(.center)

                    AdaptiveRow {
                        TextField(placeholder, text: $manualText)
                            .textFieldStyle(.roundedBorder)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .onSubmit { submit(manualText) }
                        Button("Tamam") { submit(manualText) }
                            .damgioProminent()
                            .disabled(manualText.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                .padding()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }

    private func submit(_ text: String) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        dismiss()
        onSubmit(value)
    }
}
