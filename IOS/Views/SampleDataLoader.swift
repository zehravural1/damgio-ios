import SwiftUI
import SwiftData

struct SampleDataLoader: ViewModifier {
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content.task {
            do {
                let shopDescriptor = FetchDescriptor<Shop>()
                let existingShops = try context.fetch(shopDescriptor)

                if existingShops.isEmpty {
                    try SampleData.createSampleData(context: context)
                }

                let cardDescriptor = FetchDescriptor<StampCard>()
                let cards = try context.fetch(cardDescriptor)

                var didUpdateCards = false

                for card in cards {
                    if card.cardID == nil {
                        card.cardID = UUID()
                        didUpdateCards = true
                    }
                }

                if didUpdateCards {
                    try context.save()
                    print("Eksik kart kimlikleri oluşturuldu.")
                }
            } catch {
                print("Örnek veriler veya kart kimlikleri yüklenemedi: \(error)")
            }
        }
    }
}
