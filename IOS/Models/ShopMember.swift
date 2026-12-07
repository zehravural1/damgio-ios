import Foundation
import SwiftData

/// Kasiyerin yapabileceği işlemler. İşletme sahibi bunları tek tek açıp kapatır.
enum CashierPermission: String, CaseIterable, Identifiable {
    case addStamp
    case redeemReward
    case viewHistory

    var id: String { rawValue }

    var title: String {
        switch self {
        case .addStamp:
            return "Damga ekleyebilir"
        case .redeemReward:
            return "Ödül kullandırabilir"
        case .viewHistory:
            return "İşlem geçmişini görebilir"
        }
    }

    var systemImage: String {
        switch self {
        case .addStamp:
            return "seal"
        case .redeemReward:
            return "gift"
        case .viewHistory:
            return "clock.arrow.circlepath"
        }
    }
}

/// Plan belgesindeki ShopMember varlığı: şube–kullanıcı üyeliği ve yetkileri.
@Model
final class ShopMember {
    var name: String
    var email: String
    var roleRaw: String
    var isActive: Bool
    var canAddStamp: Bool
    var canRedeemReward: Bool
    var canViewHistory: Bool
    var shop: Shop?

    var role: UserRole {
        get { UserRole(rawValue: roleRaw) ?? .cashier }
        set { roleRaw = newValue.rawValue }
    }

    init(
        name: String,
        email: String,
        role: UserRole = .cashier,
        isActive: Bool = true,
        canAddStamp: Bool = true,
        canRedeemReward: Bool = true,
        canViewHistory: Bool = true,
        shop: Shop? = nil
    ) {
        self.name = name
        self.email = email
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        self.roleRaw = role.rawValue
        self.isActive = isActive
        self.canAddStamp = canAddStamp
        self.canRedeemReward = canRedeemReward
        self.canViewHistory = canViewHistory
        self.shop = shop
    }

    /// Pasif hesap hiçbir işlemi yapamaz.
    func can(_ permission: CashierPermission) -> Bool {
        guard isActive else { return false }

        switch permission {
        case .addStamp:
            return canAddStamp
        case .redeemReward:
            return canRedeemReward
        case .viewHistory:
            return canViewHistory
        }
    }

    /// Kasiyer yalnızca kendi şubesinin kartlarında işlem yapabilir.
    /// Şubesi atanmamış kasiyer tüm kartları görür (demo kolaylığı).
    func canAccess(_ card: StampCard) -> Bool {
        guard let shop else { return true }
        return card.program?.shop?.persistentModelID == shop.persistentModelID
    }
}
