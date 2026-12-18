import SwiftUI
import SwiftData

@main
struct DamgioApp: App {
    init() {
        // Hafta 7: uygulama öndeyken de bildirim banner'ı görünsün.
        NotificationService.shared.configure()
    }

    /// Hafta 8: sunucu (Damgio Portal API) oturumu.
    @State private var auth = AuthStore()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                WelcomeView()
            }
            .environment(auth)
            .modifier(SampleDataLoader())
        }
        .modelContainer(for: [
            Shop.self,
            Program.self,
            StampCard.self,
            StampEvent.self,
            ShopMember.self
        ])
    }
}

struct WelcomeView: View {
    var body: some View {
        VStack(spacing: 20) {
            Text("damgio.")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Dijital sadakat kartın")
                .font(.headline)

            NavigationLink {
                OnlineRootView()
            } label: {
                Label("Sunucuya bağlan", systemImage: "network")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            NavigationLink {
                LoginView()
            } label: {
                Label("Çevrimdışı demo", systemImage: "iphone")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Text("Sunucu modu Damgio Portal API'sini kullanır. Çevrimdışı demo cihazdaki örnek verilerle çalışır.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .navigationTitle("Damgio")
    }
}

struct RoleSelectionView: View {
    let customerEmail: String

    var body: some View {
        List(UserRole.allCases) { role in
            NavigationLink {
                RoleHomeView(
                    role: role,
                    customerEmail: customerEmail
                )
            } label: {
                Text(role.displayName)
            }
        }
        .navigationTitle("Kullanıcı türü")
    }
}

struct RoleHomeView: View {
    let role: UserRole
    let customerEmail: String

    @ViewBuilder
    var body: some View {
        switch role {
        case .admin:
            DashboardView()

        case .cashier:
            CashierHomeView(email: customerEmail)

        case .customer:
            StampCardListView(customerEmail: customerEmail)
        }
    }
}