import Foundation
import SwiftData

enum StampEventType: String, Codable {
    case stampAdded = "Damga eklendi"
    case rewardRedeemed = "Ödül kullanıldı"
}

@Model
final class StampEvent {
    var eventType: String
    var eventDate: Date
    var cashierID: String
    var stampCard: StampCard?

    init(
        eventType: StampEventType,
        eventDate: Date = .now,
        cashierID: String,
        stampCard: StampCard
    ) {
        self.eventType = eventType.rawValue
        self.eventDate = eventDate
        self.cashierID = cashierID
        self.stampCard = stampCard
    }
}
