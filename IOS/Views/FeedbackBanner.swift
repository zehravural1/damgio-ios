import SwiftUI

/// Hafta 7: Uyarı penceresi (alert) yerine ekranın üstünde kısa süre görünen geri bildirim.
/// İşlemi durdurmaz; istenirse "Geri al" gibi tek bir eylem taşır.
struct FeedbackMessage: Identifiable, Equatable {
    enum Kind {
        case success
        case reward
        case info
        case error

        var systemImage: String {
            switch self {
            case .success:
                return "checkmark.circle.fill"
            case .reward:
                return "gift.fill"
            case .info:
                return "info.circle.fill"
            case .error:
                return "exclamationmark.triangle.fill"
            }
        }

        var tint: Color {
            switch self {
            case .success:
                return .green
            case .reward:
                return .orange
            case .info:
                return .blue
            case .error:
                return .red
            }
        }
    }

    let id = UUID()
    let kind: Kind
    let title: String
    var detail: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    static func == (lhs: FeedbackMessage, rhs: FeedbackMessage) -> Bool {
        lhs.id == rhs.id
    }

    /// Eylem içeren mesajlar daha uzun ekranda kalır.
    var duration: Duration {
        action == nil ? .seconds(2.5) : .seconds(6)
    }
}

private struct FeedbackBannerModifier: ViewModifier {
    @Binding var message: FeedbackMessage?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let current = message {
                    FeedbackBannerView(message: current) {
                        message = nil
                    }
                    .padding(.horizontal)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .id(current.id)
                    .task(id: current.id) {
                        try? await Task.sleep(for: current.duration)
                        if message?.id == current.id {
                            message = nil
                        }
                    }
                }
            }
            .animation(.spring(duration: 0.35), value: message)
            .sensoryFeedback(trigger: message) { _, newValue in
                switch newValue?.kind {
                case .success:
                    return .success
                case .reward:
                    return .impact(weight: .heavy)
                case .error:
                    return .error
                case .info, .none:
                    return nil
                }
            }
            .onChange(of: message) { _, newValue in
                // VoiceOver kullanıcıları da sonucu duysun.
                if let newValue {
                    AccessibilityNotification.Announcement(newValue.title).post()
                }
            }
    }
}

private struct FeedbackBannerView: View {
    let message: FeedbackMessage
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: message.kind.systemImage)
                .font(.title3)
                .foregroundStyle(message.kind.tint)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(message.title)
                    .font(.subheadline.weight(.semibold))

                if let detail = message.detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            if let actionTitle = message.actionTitle, let action = message.action {
                Button(actionTitle) {
                    action()
                    dismiss()
                }
                .font(.subheadline.bold())
                .buttonStyle(.borderless)
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .contentShape(Rectangle())
        .onTapGesture(perform: dismiss)
        .accessibilityElement(children: .contain)
    }
}

extension View {
    /// `message` dolduğunda ekranın üstünde banner gösterir, süre dolunca kendiliğinden kapanır.
    func feedbackBanner(_ message: Binding<FeedbackMessage?>) -> some View {
        modifier(FeedbackBannerModifier(message: message))
    }
}
