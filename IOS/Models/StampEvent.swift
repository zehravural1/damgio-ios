import Foundation
import SwiftData

/// Bir sadakat kartında gerçekleşen damga / ödül hareketinin türü.
enum StampEventType: String, CaseIterable, Identifiable {
    case stampAdded
    case rewardRedeemed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stampAdded:
            return "Damga eklendi"
        case .rewardRedeemed:
            return "Ödül kullanıldı"
        }
    }

    var systemImage: String {
        switch self {
        case .stampAdded:
            return "seal.fill"
        case .rewardRedeemed:
            return "gift.fill"
        }
    }
}

/// Plan belgesindeki StampEvent varlığı: StampCard (N–1), işlemi yapan kullanıcı.
@Model
final class StampEvent {
    /// SwiftData'da enum yerine ham değer saklanır; `type` ile okunur.
    var typeRaw: String
    var createdAt: Date
    var performedByName: String
    var performedByEmail: String
    /// İşlemden sonraki damga sayısı (ör. 4/10 gösterimi için).
    var stampCountAfter: Int
    var card: StampCard?

    var type: StampEventType {
        StampEventType(rawValue: typeRaw) ?? .stampAdded
    }

    init(
        type: StampEventType,
        createdAt: Date = .now,
        performedByName: String,
        performedByEmail: String,
        stampCountAfter: Int,
        card: StampCard? = nil
    ) {
        self.typeRaw = type.rawValue
        self.createdAt = createdAt
        self.performedByName = performedByName
        self.performedByEmail = performedByEmail
        self.stampCountAfter = stampCountAfter
        self.card = card
    }
}
