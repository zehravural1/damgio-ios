import SwiftUI

struct DashboardView: View {
    var body: some View {
        List {
            NavigationLink("İşletmeler") {
                ShopListView()
            }

            NavigationLink("Sadakat Programları") {
                ProgramListView()
            }

            NavigationLink("Müşteri Kartları") {
                StampCardListView()
            }

            NavigationLink("Kasiyer Yetkileri") {
                CashierPermissionsView()
            }

            NavigationLink("İşlem Geçmişi") {
                StampEventHistoryView()
            }
        }
        .navigationTitle("Damgio Yönetimi")
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
}
