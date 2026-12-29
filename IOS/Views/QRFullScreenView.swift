import SwiftUI

/// Kasada kolay okunması için QR'ı büyük ve tam parlaklıkta gösterir.
/// Ekran kapanınca eski parlaklığa döner.
struct QRFullScreenView: View {
    let card: StampCard

    @Environment(\.dismiss) private var dismiss
    @State private var previousBrightness: CGFloat?

    var body: some View {
        VStack(spacing: 20) {
            Text(card.program?.shop?.name ?? "İşletme")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            if let image = QRCodeGenerator.image(for: "damgio://card/\(card.cardCode)") {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .padding(24)
                    .accessibilityLabel("Kart QR kodu, \(card.cardCode)")
            }

            Text(card.cardCode)
                .font(.title2.monospaced().bold())
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Button("Kapat") {
                dismiss()
            }
            .damgioProminent()
            .foregroundStyle(.white)
        }
        .foregroundStyle(.black)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
        .onAppear {
            previousBrightness = UIScreen.main.brightness
            UIScreen.main.brightness = 1
        }
        .onDisappear {
            if let previousBrightness {
                UIScreen.main.brightness = previousBrightness
            }
        }
    }
}
