import SwiftUI

/// Hafta 7: Kâğıt kart gibi damga yuvaları. Yeni damga eklenince yuva yaylanarak dolar.
struct StampDotsView: View {
    let filled: Int
    let total: Int

    private var safeTotal: Int { max(total, 0) }

    var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: min(max(safeTotal, 1), 5)),
            spacing: 10
        ) {
            ForEach(0..<safeTotal, id: \.self) { index in
                let isFilled = index < filled
                let isLast = index == safeTotal - 1

                ZStack {
                    Circle()
                        .fill(isFilled ? Color.accentColor : Color.clear)

                    Circle()
                        .strokeBorder(
                            isFilled ? Color.clear : Color.secondary.opacity(0.35),
                            style: StrokeStyle(lineWidth: 1.5, dash: isLast ? [3, 3] : [])
                        )

                    if isFilled {
                        Image(systemName: "checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .transition(.scale.combined(with: .opacity))
                    } else if isLast {
                        Image(systemName: "gift")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 32, height: 32)
                .scaleEffect(isFilled && index == filled - 1 ? 1.1 : 1)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.55), value: filled)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(min(filled, safeTotal)) / \(safeTotal) damga")
    }

    /// "Ödüle 3 damga kaldı" / "Ödül hazır" metni.
    static func remainingText(filled: Int, total: Int) -> String {
        let remaining = total - filled
        return remaining <= 0 ? "Ödül hazır 🎉" : "Ödüle \(remaining) damga kaldı"
    }
}

#Preview {
    StampDotsView(filled: 4, total: 10)
        .padding()
}
