import Foundation
import UserNotifications

/// Damga ve ödül bildirimleri (yerel bildirim). Sunucu olmadığı için bildirim,
/// işlemin yapıldığı cihazda gösterilir; ayrı cihaza göndermek APNs gerektirir.
enum NotificationService {
    static let enabledKey = "stampNotificationsEnabled"

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    static func requestPermission() async -> Bool {
        let granted = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])
        return granted ?? false
    }

    /// Damga eklendikten sonra çağrılır.
    static func notifyStampAdded(to card: StampCard) {
        guard let program = card.program else { return }
        let text = message(
            stampCount: card.stampCount,
            requiredStamps: program.requiredStamps,
            reward: program.reward
        )
        send(title: text.title, body: text.body, cardCode: card.cardCode)
    }

    static func notifyRewardRedeemed(for card: StampCard) {
        send(
            title: "Ödülünü kullandın",
            body: "Afiyet olsun! Kartın yeni damgalar için hazır.",
            cardCode: card.cardCode
        )
    }

    static func message(
        stampCount: Int,
        requiredStamps: Int,
        reward: String
    ) -> (title: String, body: String) {
        let remaining = requiredStamps - stampCount

        if remaining <= 0 {
            return ("Ödül kazandın 🎉", "\(reward) seni bekliyor.")
        }

        if remaining == 1 {
            return ("Son 1 damga!", "Bir damga sonra ödülün: \(reward)")
        }

        return ("Damgan eklendi", "\(stampCount)/\(requiredStamps) · Ödüle \(remaining) damga kaldı.")
    }

    private static func send(title: String, body: String, cardCode: String) {
        guard isEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        // Aynı kartın yeni bildirimi eskisinin yerine geçer.
        let request = UNNotificationRequest(
            identifier: "card-\(cardCode)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}

/// Uygulama açıkken de bildirimin görünmesini sağlar.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}
