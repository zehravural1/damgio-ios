import UIKit
import CoreImage.CIFilterBuiltins

/// Müşteri kartının QR görselini üretir (Core Image, ek paket gerekmez).
enum QRCodeGenerator {
    private static let context = CIContext()
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for text: String, scale: CGFloat = 10) -> UIImage? {
        // Ekran her çizildiğinde QR'ı yeniden üretmemek için sonucu sakla.
        let key = "\(text)-\(scale)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"

        guard let output = filter.outputImage?
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale)),
              let cgImage = context.createCGImage(output, from: output.extent)
        else {
            return nil
        }

        let image = UIImage(cgImage: cgImage)
        cache.setObject(image, forKey: key)
        return image
    }
}
