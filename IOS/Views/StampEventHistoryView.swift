import SwiftUI
import SwiftData

/// StampEvent geçmişi. `card` verilirse yalnızca o kartın, `shop` verilirse
/// yalnızca o işletmenin hareketleri gösterilir; ikisi de nil ise tümü.
struct StampEventHistoryView: View {
    let card: StampCard?
    let shop: Shop?

    @Query private var allEvents: [StampEvent]

    @State private var filter: HistoryFilter = .all

    init(card: StampCard? = nil, shop: Shop? = nil) {
        self.card = card
        self.shop = shop

        // Satırlar kart adını gösterdiği için kartları tek sorguda birlikte getir.
        var descriptor = FetchDescriptor<StampEvent>(
            sortBy: [SortDescriptor(\StampEvent.createdAt, order: .reverse)]
        )
        descriptor.relationshipKeyPathsForPrefetching = [\.card]
        _allEvents = Query(descriptor)
    }

    enum HistoryFilter: String, CaseIterable, Identifiable {
        case all = "Tümü"
        case stamps = "Damga"
        case rewards = "Ödül"

        var id: Self { self }
    }

    private var events: [StampEvent] {
        allEvents.filter { event in
            if let card,
               event.card?.persistentModelID != card.persistentModelID {
                return false
            }

            if let shop,
               event.card?.program?.shop?.persistentModelID != shop.persistentModelID {
                return false
            }

            switch filter {
            case .all:
                return true
            case .stamps:
                return event.type == .stampAdded
            case .rewards:
                return event.type == .rewardRedeemed
            }
        }
    }

    var body: some View {
        // Filtreyi her çizimde bir kez çalıştır.
        let events = self.events

        List {
            Section {
                Picker("Filtre", selection: $filter) {
                    ForEach(HistoryFilter.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            }

            if events.isEmpty {
                ContentUnavailableView(
                    "Henüz işlem yok",
                    systemImage: "clock",
                    description: Text("Damga eklendiğinde veya ödül kullanıldığında burada görünür.")
                )
            } else {
                Section(title: "\(events.count) işlem") {
                    ForEach(events) { event in
                        StampEventRow(event: event, showCustomer: card == nil)
                    }
                }
            }
        }
        .navigationTitle(card.map { "\($0.customerName) · Geçmiş" } ?? "İşlem Geçmişi")
    }
}

struct StampEventRow: View {
    let event: StampEvent
    var showCustomer = true

    var body: some View {
        AdaptiveRow {
            Image(systemName: event.type.systemImage)
                .foregroundStyle(event.type == .stampAdded ? Color.damgioGreen : Color.damgioOrange)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text(event.type.title)
                    .font(.subheadline.weight(.semibold))

                if showCustomer {
                    Text(event.card?.customerName ?? "Silinmiş kart")
                        .font(.caption)
                }

                Text("İşlemi yapan: \(event.performedByName)")
                    .font(.caption)
                    .foregroundStyle(Color.damgioSecondary)
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 3) {
                Text(event.createdAt, format: .dateTime.day().month().hour().minute())
                    .font(.caption)

                if let required = event.card?.program?.requiredStamps {
                    Text("\(event.stampCountAfter)/\(required)")
                        .font(.caption2)
                        .foregroundStyle(Color.damgioSecondary)
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
