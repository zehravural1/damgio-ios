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
                        .fill(filled ? Color.accentColor : Color.secondary.opacity(0.15))
                    Image(systemName: isReward ? "gift.fill" : "seal.fill")
                        .font(.caption)
                        .foregroundStyle(filled ? Color.white : Color.secondary)
                }
                .frame(height: 40)
                .animation(.spring(duration: 0.35), value: filled)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(current) / \(required) damga")
    }
}

/// API'den gelen işlem geçmişi satırları (müşteri ve kasiyer ekranları ortak kullanır).
struct APIEventRows: View {
    let events: [APIStampEventDTO]

    var body: some View {
        if events.isEmpty {
            Text("Henüz işlem yok.")
                .foregroundStyle(.secondary)
        } else {
            ForEach(events) { event in
                HStack(spacing: 12) {
                    Image(systemName: event.systemImage)
                        .foregroundStyle(event.type == "Stamp" ? Color.accentColor : Color.orange)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.typeLabel.isEmpty ? event.type : event.typeLabel)
                            .font(.subheadline.weight(.semibold))
                        if !event.detailText.isEmpty {
                            Text(event.detailText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text(event.createdAt, format: .dateTime.day().month().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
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
            VStack(spacing: 16) {
                ZStack {
                    QRScannerView(
                        onCode: { code in
                            submit(code)
                        },
                        onError: { message in
                            cameraError = message
                        },
                        onInvalid: { _ in
                            cameraError = "Bu QR burada kullanılamaz. Doğru kodu okut."
                        },
                        accepts: accepts
                    )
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
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                HStack {
                    TextField(placeholder, text: $manualText)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onSubmit { submit(manualText) }
                    Button("Tamam") { submit(manualText) }
                        .buttonStyle(.borderedProminent)
                        .disabled(manualText.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                Spacer()
            }
            .padding()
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

/// Kısa süreli bilgi bandı (başarılı işlem sonrası).
struct ToastBanner: View {
    let text: String
    var isWarning = false

    var body: some View {
        Label(text, systemImage: isWarning ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isWarning ? Color.orange : Color.green, in: Capsule())
            .shadow(radius: 4)
            .padding(.top, 8)
            .transition(.move(edge: .top).combined(with: .opacity))
    }
}
