import SwiftUI
import SwiftData

struct StampEventHistoryView: View {
    @Query(sort: \StampEvent.eventDate, order: .reverse)
    private var events: [StampEvent]

    var body: some View {
        List {
            if events.isEmpty {
                ContentUnavailableView(
                    "Henüz işlem bulunmuyor",
                    systemImage: "clock"
                )
            } else {
                ForEach(events) { event in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(event.eventType)
                                .font(.headline)

                            Spacer()

                            Image(
                                systemName: event.eventType == StampEventType.stampAdded.rawValue
                                    ? "stamp"
                                    : "gift"
                            )
                            .foregroundStyle(
                                event.eventType == StampEventType.stampAdded.rawValue
                                    ? .blue
                                    : .green
                            )
                        }

                        Text(
                            "Müşteri: \(event.stampCard?.customerName ?? "Kart bulunamadı")"
                        )
                        .font(.subheadline)

                        Text("Kasiyer: \(event.cashierID)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(
                            event.eventDate.formatted(
                                date: .abbreviated,
                                time: .shortened
                            )
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .navigationTitle("İşlem Geçmişi")
    }
}
