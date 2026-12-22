import Foundation
import SwiftData

@Model
final class StampCard {
    var customerName: String
    var stampCount: Int
    var lifetimeStamps: Int
    var availableRewards: Int
    var program: Program?
    var customerEmail: String?

    /// QR kodun içeriği. Kasiyer bu kodu okutarak kartı bulur (ör. DMG-1A2B3C4D).
    /// Varsayılan değer, eski kayıtların SwiftData tarafından taşınabilmesi içindir;
    /// boş kalan kodlar SampleDataLoader tarafından doldurulur.
    var cardCode: String = ""

    /// Karta ait damga/ödül hareketleri. Kart silinirse geçmişi de silinir.
    @Relationship(deleteRule: .cascade, inverse: \StampEvent.card)
    var events: [StampEvent] = []

    init(
        customerName: String,
        stampCount: Int = 0,
        lifetimeStamps: Int = 0,
        availableRewards: Int = 0,
        program: Program? = nil,
        customerEmail: String? = nil,
        cardCode: String? = nil
    ) {
        self.customerName = customerName
        self.stampCount = stampCount
        self.lifetimeStamps = lifetimeStamps
        self.availableRewards = availableRewards
        self.program = program
        self.customerEmail = customerEmail
        self.cardCode = cardCode ?? StampCard.makeCode()
    }

    /// En yeni hareket en üstte.
    var sortedEvents: [StampEvent] {
        events.sorted { $0.createdAt > $1.createdAt }
    }

    static func makeCode() -> String {
        let raw = UUID().uuidString
            .replacingOccurrences(of: "-", with: "")
            .prefix(8)
        return "DMG-\(raw)"
    }

    /// QR'dan veya elle girilen metni karşılaştırılabilir koda çevirir.
    /// "damgio://card/DMG-1001" ve " dmg-1001 " gibi girişleri "DMG-1001" yapar.
    static func normalizeCode(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let lastPart = trimmed.split(separator: "/").last.map(String.init) ?? trimmed
        return lastPart.uppercased()
    }

    /// QR veya NFC içeriği bir Damgio kartıysa kodunu, değilse nil döndürür.
    /// Web adresi gibi yabancı içerikler böylece kart aramasına hiç gitmez.
    static func scannedCode(from raw: String) -> String? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        if text.contains("://"), !text.lowercased().hasPrefix("damgio://card/") {
            return nil
        }

        let code = normalizeCode(text)
        return code.hasPrefix("DMG-") && code.count > 4 ? code : nil
    }
}
