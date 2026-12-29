import SwiftUI

/// Damga sayısı ve ilerleme çubuğu. VoiceOver ikisini tek cümle olarak okur.
struct StampProgressView: View {
    let title: String
    let stampCount: Int
    let requiredStamps: Int

    var body: some View {
        VStack(spacing: 8) {
            // Yan yana sığmazsa (büyük yazı) alt alta geçer, metin kesilmez.
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(title)
                    Spacer()
                    count
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .fixedSize(horizontal: false, vertical: true)
                    count
                }
                .frame(maxWidth: .infinity, alignment: .leading)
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

    private var count: some View {
        Text("\(stampCount)/\(requiredStamps)")
            .fontWeight(.semibold)
    }
}
