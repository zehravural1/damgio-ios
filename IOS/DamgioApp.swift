import SwiftUI
import SwiftData
import UserNotifications

@main
struct DamgioApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                WelcomeView()
            }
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
                .accessibilityLabel("Damgio")

            Text("Dijital sadakat kartın")
                .font(.headline)

            NavigationLink("Devam et") {
                LoginView()
            }
            .buttonStyle(.borderedProminent)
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