import Foundation
import UserNotifications

/// Hafta 7: Müşteriye damga / ödül bildirimi.
///
/// Gerçek sistemde bu bildirim sunucudan müşterinin telefonuna push olarak gider.
/// Bu sürümde uygulama tek cihazda çalıştığı için yerel bildirim (UserNotifications)
/// kullanılır: kasiyer damga ekleyince aynı cihazda müşteri bildirimi görünür.
final class NotificationService: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()

    /// Uygulama açılışında çağrılır; uygulama öndeyken de bildirim banner'ı görünsün.
    func configure() {
        center.delegate = self
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// Kart üzerindeki işlemden sonra müşteriye uygun bildirimi planlar.
    func notifyCustomer(after type: StampEventType, card: StampCard) {
        guard let program = card.program else { return }

        let shopName = program.shop?.name ?? "Damgio"
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.threadIdentifier = card.cardCode

        switch type {
        case .stampAdded:
            let remaining = program.requiredStamps - card.stampCount

            if remaining <= 0 {
                content.title = "Ödül kazandın 🎉"
                content.body = "\(shopName): \(program.reward) seni bekliyor. Kasada QR kodunu göstermen yeterli."
            } else if remaining == 1 {
                content.title = "Ödüle 1 damga kaldı"
                content.body = "\(shopName): bir sonraki ziyaretinde \(program.reward) senin."
            } else {
                content.title = "Damga eklendi"
                content.body = "\(shopName): \(card.stampCount)/\(program.requiredStamps). Ödüle \(remaining) damga kaldı."
            }

        case .rewardRedeemed:
            content.title = "Afiyet olsun!"
            content.body = "\(shopName): \(program.reward) kullanıldı. Yeni kartın başladı."
        }

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )

        center.add(request)
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}
