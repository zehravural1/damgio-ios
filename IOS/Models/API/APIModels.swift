import Foundation

// Damgio Portal Web API (v1) veri modelleri.
// Kaynak sözleşme: damgio-portal/contracts/openapi-v1.json
// Alan adları API'deki camelCase JSON ile birebir aynıdır.

// MARK: - Kimlik doğrulama

struct TokenRequest: Encodable {
    let email: String
    let password: String
}

struct TokenResponse: Decodable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
    let expiresAt: Date
    let user: CurrentUserDTO
}

struct CurrentUserDTO: Codable, Equatable {
    let id: String
    let fullName: String
    let email: String?
    let phoneNumber: String?
    let roles: [String]

    /// API rollerini uygulamadaki `UserRole` karşılıklarına çevirir.
    var appRoles: [UserRole] {
        roles.compactMap { UserRole(rawValue: $0) }
    }

    var displayName: String {
        fullName.isEmpty ? (email ?? "Kullanıcı") : fullName
    }
}

// MARK: - Müşteri

struct CustomerCardDTO: Decodable, Identifiable, Hashable {
    let cardId: Int
    let shopId: Int
    let shopName: String
    let shopSlug: String
    let programId: Int
    let programName: String
    let rewardName: String
    let currentStamps: Int
    let requiredStamps: Int
    let lifetimeStamps: Int
    let lastStampAt: Date?
    let canStampNow: Bool
    let cooldownSeconds: Int

    var id: Int { cardId }

    /// Kasada okutulacak QR içeriği. Kasiyer ekranı bu değerden kart numarasını çıkarır.
    var qrPayload: String { "damgio://card/\(cardId)" }
}

struct TapRequest: Encodable {
    let slug: String
    let key: String
}

struct TapResponseDTO: Decodable {
    let success: Bool
    let message: String
    let rewardEarned: Bool
    let currentStamps: Int
    let requiredStamps: Int
    let lifetimeStamps: Int
    let rewardName: String
    let cardId: Int
    let shopName: String
    let remainingCooldownSeconds: Int
}

// MARK: - İşlem geçmişi

struct APIStampEventDTO: Decodable, Identifiable, Hashable {
    let id: Int64
    let stampCardId: Int
    let type: String
    let source: String
    let actorUserName: String?
    let deviceName: String?
    let typeLabel: String
    let sourceLabel: String
    let createdAt: Date

    var systemImage: String {
        switch type {
        case "RewardEarned": return "star.fill"
        case "RewardUsed": return "gift.fill"
        default: return source == "Tap" ? "wave.3.right" : "seal.fill"
        }
    }

    /// "Kasa Manuel · Demo Kasiyer" veya "NFC · Kasa 1 NFC Tokmak"
    var detailText: String {
        let who = actorUserName ?? deviceName
        return [sourceLabel, who].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

struct StampEventPageDTO: Decodable {
    let stampCardId: Int
    let page: Int
    let pageSize: Int
    let totalCount: Int
    let items: [APIStampEventDTO]

    /// Müşteri kart listesi ödül sayısı döndürmediği için geçmişten hesaplanır.
    /// Geçmişin tamamı bu sayfada değilse kesin sayı bilinemez, nil döner.
    var availableRewards: Int? {
        guard items.count == totalCount else { return nil }
        let earned = items.filter { $0.type == "RewardEarned" }.count
        let used = items.filter { $0.type == "RewardUsed" }.count
        return max(0, earned - used)
    }
}

// MARK: - Kasiyer (Desk)

struct DeskShopDTO: Decodable, Identifiable, Hashable {
    let id: Int
    let name: String
}

struct DeskCardDTO: Decodable, Identifiable, Hashable {
    let cardId: Int
    let shopId: Int
    let shopName: String
    let customerName: String
    let email: String?
    let phoneNumber: String?
    let programName: String
    let rewardName: String
    let currentStamps: Int
    let requiredStamps: Int
    let lifetimeStamps: Int
    let availableRewards: Int
    let lastStampAt: Date?
    let remainingCooldownSeconds: Int

    var id: Int { cardId }
}

struct DeskActionResponse: Decodable {
    let message: String
    let rewardEarned: Bool
    let card: DeskCardDTO?
}

// MARK: - Yönetici

struct AdminCardDTO: Decodable, Identifiable, Hashable {
    let id: Int
    let userFullName: String?
    let userEmail: String?
    let programName: String
    let shopName: String
    let currentStamps: Int
    let requiredStamps: Int
    let lifetimeStamps: Int
    let lastStampAt: Date?

    var customerName: String {
        if let userFullName, !userFullName.isEmpty { return userFullName }
        return userEmail ?? "İsimsiz müşteri"
    }
}

// MARK: - Hata

struct APIErrorBody: Decodable {
    let code: String
    let message: String
    let details: [String: [String]]?
}
