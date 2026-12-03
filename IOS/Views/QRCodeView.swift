import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

struct QRCodeView: View {
    let payload: String

    @State private var qrImage: UIImage?

    var body: some View {
        VStack(spacing: 10) {
            if let qrImage {
                Image(uiImage: qrImage)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 190, height: 190)
                    .padding(12)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("Sadakat kartı QR kodu")
            } else {
                ContentUnavailableView(
                    "QR kod oluşturulamadı",
                    systemImage: "qrcode"
                )
                .frame(height: 190)
            }

            Text("Kasiyere bu kodu okut")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .task(id: payload) {
            qrImage = Self.generateQRCode(from: payload)
        }
    }

    private static func generateQRCode(from value: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(value.utf8)
        filter.correctionLevel = "M"

        guard let outputImage = filter.outputImage else {
            return nil
        }

        let scaledImage = outputImage.transformed(
            by: CGAffineTransform(scaleX: 10, y: 10)
        )

        let context = CIContext()

        guard let cgImage = context.createCGImage(
            scaledImage,
            from: scaledImage.extent
        ) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }
}
