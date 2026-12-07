import Foundation
import SwiftData

/// Demo hesapları:
/// - demo@damgio.app   → Müşteri (kart kodu DMG-1001)
/// - kasa@damgio.app   → Kasiyer, tüm yetkiler açık
/// - stajyer@damgio.app → Kasiyer, sadece damga ekleyebilir
/// - herhangi bir e-posta → İşletme Sahibi
enum SampleData {
    static func createSampleData(
        context: ModelContext
    ) throws {
        let shop = Shop(
            name: "Coffee House",
            address: "Ankara"
        )

        let program = Program(
            name: "Kahve Sadakat Programı",
            requiredStamps: 10,
            reward: "1 ücretsiz kahve",
            shop: shop
        )

        let card = StampCard(
            customerName: "Zehra",
            stampCount: 3,
            lifetimeStamps: 3,
            program: program,
            customerEmail: "demo@damgio.app",
            cardCode: "DMG-1001"
        )

        let secondCard = StampCard(
            customerName: "Mert",
            stampCount: 9,
            lifetimeStamps: 19,
            program: program,
            customerEmail: "mert@example.com",
            cardCode: "DMG-1002"
        )

        context.insert(shop)
        context.insert(program)
        context.insert(card)
        context.insert(secondCard)

        createSampleMembers(shop: shop, context: context)
        createSampleEvents(for: card, context: context)

        try context.save()
    }

    static func createSampleMembers(
        shop: Shop?,
        context: ModelContext
    ) {
        context.insert(
            ShopMember(
                name: "Ayşe (Kasa)",
                email: "kasa@damgio.app",
                shop: shop
            )
        )

        context.insert(
            ShopMember(
                name: "Can (Stajyer)",
                email: "stajyer@damgio.app",
                canAddStamp: true,
                canRedeemReward: false,
                canViewHistory: false,
                shop: shop
            )
        )
    }

    /// Kartın mevcut 3 damgası için geçmiş kaydı oluşturur.
    private static func createSampleEvents(
        for card: StampCard,
        context: ModelContext
    ) {
        let day: TimeInterval = 24 * 60 * 60

        for index in 1...card.stampCount {
            context.insert(
                StampEvent(
                    type: .stampAdded,
                    createdAt: .now.addingTimeInterval(-Double(card.stampCount - index + 1) * day),
                    performedByName: "Ayşe (Kasa)",
                    performedByEmail: "kasa@damgio.app",
                    stampCountAfter: index,
                    card: card
                )
            )
        }
    }
}
