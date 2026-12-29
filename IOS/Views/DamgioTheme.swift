import SwiftUI
import UIKit

/// Ortak renkler. Marka tonu portalın design/tokens.json dosyasındaki "forestDeep" ile aynıdır;
/// koyu modda okunabilmesi için açık tonlar kullanılır.
extension Color {
    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }

    /// Bağlantı, simge ve ilerleme çubuğu rengi.
    static let damgioBrand = adaptive(light: 0x2D5E4E, dark: 0x8CC4AE)
    /// Beyaz yazılı dolu düğmeler; iki modda da aynı koyu ton.
    static let damgioForest = Color(red: 0x2D / 255, green: 0x5E / 255, blue: 0x4E / 255)
    /// Sistemin ikincil grisi açık modda düşük kontrastlıydı (8. hafta denetimi).
    static let damgioSecondary = adaptive(light: 0x55555B, dark: 0xB8B8BE)
    static let damgioGreen = adaptive(light: 0x147333, dark: 0x30D158)
    static let damgioOrange = adaptive(light: 0x9A4A00, dark: 0xFFB340)
    static let damgioRed = adaptive(light: 0xB3261E, dark: 0xFF8A80)
}

extension View {
    /// Ana işlem düğmesi: koyu yeşil zemin üstünde beyaz yazı.
    func damgioProminent() -> some View {
        buttonStyle(.borderedProminent).tint(.damgioForest)
    }
}

/// Liste içindeki işlem düğmesi: yapılamayan işlem gri, yapılabilen marka renginde görünür.
struct ActionLabel: View {
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    let systemImage: String

    var body: some View {
        let color = isEnabled ? Color.damgioBrand : Color.damgioSecondary
        Label {
            Text(title).foregroundStyle(color)
        } icon: {
            Image(systemName: systemImage).foregroundStyle(color)
        }
        .opacity(isEnabled ? 1 : 0.75)
    }
}

/// Okunaklı bölüm başlığı: büyük harfe çevrilmez, yazı boyutuyla birlikte büyür.
struct SectionTitle: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.damgioSecondary)
            .textCase(nil)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension Section where Parent == SectionTitle, Content: View, Footer == EmptyView {
    init(title: String, @ViewBuilder content: () -> Content) {
        self.init(content: content, header: { SectionTitle(title) })
    }
}

/// Normal yazı boyutunda yan yana, erişilebilirlik boyutlarında alt alta dizer.
struct AdaptiveRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ViewBuilder let content: Content

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        layout { content }
    }
}
