import UIKit
import CoreImage.CIFilterBuiltins

/// Müşteri kartının QR görselini üretir (Core Image, ek paket gerekmez).
enum QRCodeGenerator {
    private static let context = CIContext()

    static func image(for text: String, scale: CGFloat = 10) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"

        guard let output = filter.outputImage?
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale)),
              let cgImage = context.createCGImage(output, from: output.extent)
        else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }
}
