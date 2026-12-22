import SwiftUI
import SwiftData

struct SampleDataLoader: ViewModifier {
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content.task {
            do {
                #if DEBUG
                // Arayüz testleri "-resetData YES" ile temiz veriyle başlar.
                if UserDefaults.standard.bool(forKey: "resetData") {
                    try resetAllData()
                }
                #endif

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

    #if DEBUG
    private func resetAllData() throws {
        UserDefaults.standard.removeObject(forKey: NotificationService.enabledKey)
        for event in try context.fetch(FetchDescriptor<StampEvent>()) { context.delete(event) }
        for card in try context.fetch(FetchDescriptor<StampCard>()) { context.delete(card) }
        for member in try context.fetch(FetchDescriptor<ShopMember>()) { context.delete(member) }
        for program in try context.fetch(FetchDescriptor<Program>()) { context.delete(program) }
        for shop in try context.fetch(FetchDescriptor<Shop>()) { context.delete(shop) }
        try context.save()
    }
    #endif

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
