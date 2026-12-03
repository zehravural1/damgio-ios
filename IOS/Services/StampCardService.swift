
import Foundation
import SwiftData

enum StampCardServiceError: LocalizedError {
    case programNotFound
    case invalidStampRequirement
    case invalidCardState
    case rewardMustBeRedeemedFirst
    case noRewardAvailable

    var errorDescription: String? {
        switch self {
        case .programNotFound:
            return "Bu karta bağlı bir program bulunamadı."
        case .invalidStampRequirement:
            return "Programın gerekli damga sayısı geçersiz."
        case .invalidCardState:
            return "Kartın damga veya ödül bilgileri geçersiz."
        case .rewardMustBeRedeemedFirst:
            return "Yeni damga eklemeden önce kazanılan ödül kullanılmalı."
        case .noRewardAvailable:
            return "Kullanılabilecek bir ödül bulunmuyor."
        }
    }
}

enum StampCardService {

    static func addStamp(
        to card: StampCard,
        context: ModelContext,
        cashierID: String = "demo-cashier"
    ) throws {

        guard let program = card.program else {
            throw StampCardServiceError.programNotFound
        }

        guard program.requiredStamps > 0 else {
            throw StampCardServiceError.invalidStampRequirement
        }

        guard card.stampCount >= 0,
              card.lifetimeStamps >= 0,
              card.availableRewards >= 0 else {
            throw StampCardServiceError.invalidCardState
        }

        guard card.stampCount < program.requiredStamps else {
            throw StampCardServiceError.rewardMustBeRedeemedFirst
        }

        let previousStampCount = card.stampCount
        let previousLifetimeStamps = card.lifetimeStamps
        let previousAvailableRewards = card.availableRewards

        card.stampCount += 1
        card.lifetimeStamps += 1

        if card.stampCount == program.requiredStamps {
            card.availableRewards += 1
        }

        let event = StampEvent(
            eventType: .stampAdded,
            cashierID: cashierID,
            stampCard: card
        )

        context.insert(event)

        do {
            try context.save()
        } catch {
            card.stampCount = previousStampCount
            card.lifetimeStamps = previousLifetimeStamps
            card.availableRewards = previousAvailableRewards

            context.delete(event)

            throw error
        }
    }

    static func redeemReward(
        for card: StampCard,
        context: ModelContext,
        cashierID: String = "demo-cashier"
    ) throws {

        guard card.stampCount >= 0,
              card.lifetimeStamps >= 0,
              card.availableRewards >= 0 else {
            throw StampCardServiceError.invalidCardState
        }

        guard card.availableRewards > 0 else {
            throw StampCardServiceError.noRewardAvailable
        }

        let previousStampCount = card.stampCount
        let previousAvailableRewards = card.availableRewards

        card.availableRewards -= 1
        card.stampCount = 0

        let event = StampEvent(
            eventType: .rewardRedeemed,
            cashierID: cashierID,
            stampCard: card
        )

        context.insert(event)

        do {
            try context.save()
        } catch {
            card.stampCount = previousStampCount
            card.availableRewards = previousAvailableRewards

            context.delete(event)

            throw error
        }
    }
}
