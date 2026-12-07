import SwiftUI
import SwiftData

struct SampleDataLoader: ViewModifier {
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content.task {
            do {
                let existingShops = try context.fetch(FetchDescriptor<Shop>())

                guard !existingShops.isEmpty else {
                    try SampleData.createSampleData(context: context)
                    return
                }

                // 6. hafta öncesi kurulmuş verileri tamamla.
                try upgradeExistingData(firstShop: existingShops.first)
            } catch {
                print("Örnek veriler eklenemedi: \(error)")
            }
        }
    }

    private func upgradeExistingData(firstShop: Shop?) throws {
        var changed = false

        if try context.fetchCount(FetchDescriptor<ShopMember>()) == 0 {
            SampleData.createSampleMembers(shop: firstShop, context: context)
            changed = true
        }

        for card in try context.fetch(FetchDescriptor<StampCard>()) where card.cardCode.isEmpty {
            card.cardCode = StampCard.makeCode()
            changed = true
        }

        if changed {
            try context.save()
        }
    }
}
