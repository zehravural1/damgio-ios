import SwiftUI
import UIKit

extension Color {
    /// Sistem yeşili beyaz üstünde düşük kontrastlı; açık modda daha koyu ton kullanılır.
    static let damgioGreen = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .systemGreen
            : UIColor(red: 0.08, green: 0.45, blue: 0.20, alpha: 1)
    })
}

/// Damga sayısı ve ilerleme çubuğu. VoiceOver ikisini tek cümle olarak okur.
struct StampProgressView: View {
    let title: String
    let stampCount: Int
    let requiredStamps: Int

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                Text("\(stampCount)/\(requiredStamps)")
                    .fontWeight(.semibold)
            }

            ProgressView(
                value: Double(min(stampCount, requiredStamps)),
                total: Double(max(requiredStamps, 1))
            )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(stampCount)/\(requiredStamps) damga")
    }
}
