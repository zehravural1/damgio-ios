import SwiftUI
import SwiftData

/// Kasiyerin erişebildiği müşteri kartları (yalnızca kendi şubesi).
struct CashierStampView: View {
    let member: ShopMember?

    @Query(sort: \StampCard.customerName)
    private var allCards: [StampCard]

    init(member: ShopMember? = nil) {
        self.member = member
    }

    private var cards: [StampCard] {
        guard let member else { return allCards }
        return allCards.filter { member.canAccess($0) }
    }

    var body: some View {
        List {
            if cards.isEmpty {
                ContentUnavailableView(
                    "Müşteri kartı bulunamadı",
                    systemImage: "person.crop.rectangle"
                )
            }

            ForEach(cards) { card in
                NavigationLink {
                    CashierCardDetailView(card: card, member: member)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(card.customerName)
                            .font(.headline)

                        Text(card.program?.name ?? "Program belirtilmemiş")
                            .font(.subheadline)
                            .foregroundStyle(Color.damgioSecondary)

                        if let program = card.program {
                            Text("Damga \(card.stampCount)/\(program.requiredStamps) · Ödül \(card.availableRewards)")
                                .font(.caption)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Müşteri Kartları")
    }
}
