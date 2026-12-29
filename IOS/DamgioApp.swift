import SwiftUI
import SwiftData
import UserNotifications

@main
struct DamgioApp: App {
    /// Sunucu (Damgio Portal API) oturumu.
    @State private var auth = AuthStore()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                WelcomeView()
            }
            .environment(auth)
            .tint(.damgioBrand)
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
        ScrollView {
            content
        }
        .defaultScrollAnchor(.center)
        .navigationTitle("Damgio")
    }

    private var content: some View {
        VStack(spacing: 20) {
            Text("damgio.")
                .font(.largeTitle)
                .fontWeight(.bold)
                .accessibilityLabel("Damgio")

            Text("Dijital sadakat kartın")
                .font(.headline)

            NavigationLink {
                OnlineRootView()
            } label: {
                Label("Sunucuya bağlan", systemImage: "network")
                    .frame(maxWidth: .infinity)
            }
            .damgioProminent()

            NavigationLink {
                LoginView()
            } label: {
                Label("Çevrimdışı demo", systemImage: "iphone")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Text("Sunucu modu Damgio Portal API'sini kullanır. Çevrimdışı demo cihazdaki örnek verilerle çalışır.")
                .font(.caption)
                .foregroundStyle(Color.damgioSecondary)
                .multilineTextAlignment(.center)
        }
        .padding()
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