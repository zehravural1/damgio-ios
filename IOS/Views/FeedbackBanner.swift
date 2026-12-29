import SwiftUI

/// İşlem sonucunu ekranı kapatmadan gösteren kısa mesaj.
struct FeedbackMessage: Identifiable, Equatable {
    enum Style {
        case success
        case reward
        case error

        var systemImage: String {
            switch self {
            case .success:
                return "checkmark.circle.fill"
            case .reward:
                return "gift.fill"
            case .error:
                return "exclamationmark.triangle.fill"
            }
        }

        var color: Color {
            switch self {
            case .success:
                return .damgioGreen
            case .reward:
                return .damgioOrange
            case .error:
                return .damgioRed
            }
        }

        var haptic: SensoryFeedback {
            self == .error ? .error : .success
        }
    }

    let id = UUID()
    let style: Style
    let title: String
    let detail: String
}

private struct FeedbackBannerModifier: ViewModifier {
    @Binding var message: FeedbackMessage?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    /// VoiceOver açıkken okumaya zaman kalması için bant daha uzun durur.
    /// Arayüz testleri süreyi "-bannerSeconds" ile uzatır.
    private var duration: Double {
        let override = UserDefaults.standard.double(forKey: "bannerSeconds")
        if override > 0 { return override }
        return isVoiceOverOn ? 8 : 3.5
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let message {
                    banner(message)
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .move(edge: .bottom).combined(with: .opacity)
                        )
                }
            }
            .animation(.spring(duration: 0.35), value: message)
            .sensoryFeedback(trigger: message) { _, new in
                new?.style.haptic
            }
            .task(id: message?.id) {
                guard let current = message else { return }
                AccessibilityNotification.Announcement("\(current.title). \(current.detail)").post()
                try? await Task.sleep(for: .seconds(duration))
                // Bu sırada yeni mesaj geldiyse görev iptal edilir, yeni mesaj silinmez.
                guard !Task.isCancelled else { return }
                message = nil
            }
    }

    private func banner(_ message: FeedbackMessage) -> some View {
        HStack(spacing: 12) {
            Image(systemName: message.style.systemImage)
                .font(.title3)
                .foregroundStyle(message.style.color)

            VStack(alignment: .leading, spacing: 2) {
                Text(message.title)
                    .font(.subheadline.bold())
                Text(message.detail)
                    .font(.caption)
                    .foregroundStyle(Color.damgioSecondary)
            }

            Spacer(minLength: 0)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 8, y: 3)
        .padding()
        .onTapGesture {
            self.message = nil
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    func feedbackBanner(_ message: Binding<FeedbackMessage?>) -> some View {
        modifier(FeedbackBannerModifier(message: message))
    }
}
