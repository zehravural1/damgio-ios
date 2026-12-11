import Foundation
import SwiftData

enum StampCardServiceError: LocalizedError {
    case programNotFound
    case invalidStampRequirement
    case rewardMustBeRedeemedFirst
    case noRewardAvailable
    case permissionDenied(CashierPermission)
    case inactiveMember
    case cardNotFound
    case cardBelongsToAnotherShop
    case emptyCode
    case undoNotAllowed

    var errorDescription: String? {
        switch self {
        case .programNotFound:
            return "Bu karta bağlı bir program bulunamadı."
        case .invalidStampRequirement:
            return "Programın gerekli damga sayısı geçersiz."
        case .rewardMustBeRedeemedFirst:
            return "Yeni damga eklemeden önce kazanılan ödül kullanılmalı."
        case .noRewardAvailable:
            return "Kullanılabilecek bir ödül bulunmuyor."
        case .permissionDenied(let permission):
            return "Bu işlem için yetkin yok: \(permission.title.lowercased()). İşletme sahibiyle görüş."
        case .inactiveMember:
            return "Kasiyer hesabın pasif durumda."
        case .cardNotFound:
            return "Bu koda ait bir sadakat kartı bulunamadı."
        case .cardBelongsToAnotherShop:
            return "Bu kart başka bir işletmeye ait."
        case .emptyCode:
            return "Bir kart kodu gir veya QR okut."
        case .undoNotAllowed:
            return "Bu işlem artık geri alınamaz."
        }
    }
}

enum StampCardService {

    // MARK: - Damga / ödül

    /// `member` nil ise işlem işletme sahibi (admin) adına yapılır ve yetki kontrolü atlanır.
    static func addStamp(
        to card: StampCard,
        by member: ShopMember? = nil,
        context: ModelContext
    ) throws {
        try checkPermission(.addStamp, member: member, card: card)

        guard let program = card.program else {
            throw StampCardServiceError.programNotFound
        }

        guard program.requiredStamps > 0 else {
            throw StampCardServiceError.invalidStampRequirement
        }

        guard card.stampCount < program.requiredStamps else {
            throw StampCardServiceError.rewardMustBeRedeemedFirst
        }

        card.stampCount += 1
        card.lifetimeStamps += 1

        if card.stampCount == program.requiredStamps {
            card.availableRewards += 1
        }

        recordEvent(.stampAdded, card: card, member: member, context: context)
        try context.save()
    }

    static func redeemReward(
        for card: StampCard,
        by member: ShopMember? = nil,
        context: ModelContext
    ) throws {
        try checkPermission(.redeemReward, member: member, card: card)

        guard card.availableRewards > 0 else {
            throw StampCardServiceError.noRewardAvailable
        }

        card.availableRewards -= 1
        card.stampCount = 0

        recordEvent(.rewardRedeemed, card: card, member: member, context: context)
        try context.save()
    }

    // MARK: - Geri alma (Hafta 7)

    /// Son damga, eklendikten sonra bu süre içinde geri alınabilir.
    static let undoWindow: TimeInterval = 10

    /// Yanlışlıkla eklenen son damgayı geri alır. Yalnızca kartın en son işlemi,
    /// aynı kişi tarafından ve `undoWindow` içinde eklenmiş bir damgaysa çalışır.
    /// Damga 10/10'u tamamlayıp ödül kazandırdıysa o ödül de geri alınır.
    static func undoLastStamp(
        on card: StampCard,
        by member: ShopMember? = nil,
        context: ModelContext
    ) throws {
        try checkPermission(.addStamp, member: member, card: card)

        guard let event = card.sortedEvents.first,
              event.type == .stampAdded,
              Date.now.timeIntervalSince(event.createdAt) <= undoWindow,
              event.performedByEmail == (member?.email ?? ""),
              card.stampCount > 0
        else {
            throw StampCardServiceError.undoNotAllowed
        }

        if let program = card.program,
           card.stampCount == program.requiredStamps,
           card.availableRewards > 0 {
            card.availableRewards -= 1
        }

        card.stampCount -= 1
        card.lifetimeStamps = max(card.lifetimeStamps - 1, 0)

        card.events.removeAll { $0.persistentModelID == event.persistentModelID }
        context.delete(event)
        try context.save()
    }

    // MARK: - QR ile kart bulma

    static func findCard(
        code input: String,
        for member: ShopMember? = nil,
        context: ModelContext
    ) throws -> StampCard {
        let code = StampCard.normalizeCode(input)

        guard !code.isEmpty else {
            throw StampCardServiceError.emptyCode
        }

        let descriptor = FetchDescriptor<StampCard>(
            predicate: #Predicate<StampCard> { card in
                card.cardCode == code
            }
        )

        guard let card = try context.fetch(descriptor).first else {
            throw StampCardServiceError.cardNotFound
        }

        if let member, !member.canAccess(card) {
            throw StampCardServiceError.cardBelongsToAnotherShop
        }

        return card
    }

    // MARK: - Yardımcılar

    private static func checkPermission(
        _ permission: CashierPermission,
        member: ShopMember?,
        card: StampCard
    ) throws {
        guard let member else { return }

        guard member.isActive else {
            throw StampCardServiceError.inactiveMember
        }

        guard member.can(permission) else {
            throw StampCardServiceError.permissionDenied(permission)
        }

        guard member.canAccess(card) else {
            throw StampCardServiceError.cardBelongsToAnotherShop
        }
    }

    private static func recordEvent(
        _ type: StampEventType,
        card: StampCard,
        member: ShopMember?,
        context: ModelContext
    ) {
        let event = StampEvent(
            type: type,
            performedByName: member?.name ?? "İşletme Sahibi",
            performedByEmail: member?.email ?? "",
            stampCountAfter: card.stampCount,
            card: card
        )
        context.insert(event)
    }
}
