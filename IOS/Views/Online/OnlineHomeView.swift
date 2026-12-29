import SwiftUI

/// Sunucu modunun giriş noktası: oturum yoksa giriş, varsa role göre ekran.
@MainActor
struct OnlineRootView: View {
    @Environment(AuthStore.self) private var auth

    var body: some View {
        Group {
            if auth.isRestoring {
                ProgressView("Oturum kontrol ediliyor…")
            } else if let user = auth.user, auth.token != nil {
                OnlineHomeView(user: user)
            } else {
                OnlineLoginView()
            }
        }
        .task { await auth.restore() }
    }
}

/// Token'daki rollere göre açılan ana ekran.
/// Tek rol varsa doğrudan o ekran, birden fazla rol varsa seçim listesi gösterilir.
@MainActor
struct OnlineHomeView: View {
    @Environment(AuthStore.self) private var auth
    let user: CurrentUserDTO

    private var roles: [UserRole] {
        let roles = user.appRoles
        return roles.isEmpty ? [.customer] : roles
    }

    var body: some View {
        Group {
            if roles.count == 1, let role = roles.first {
                screen(for: role)
            } else {
                List {
                    Section {
                        Text("Merhaba, \(user.displayName)")
                            .font(.headline)
                    }
                    Section(title: "Rollerin") {
                        ForEach(roles) { role in
                            NavigationLink(role.displayName) {
                                screen(for: role)
                            }
                        }
                    }
                }
                .navigationTitle("Damgio")
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Text(user.displayName)
                    Text(user.email ?? "")
                    Button("Çıkış yap", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                        auth.signOut()
                    }
                } label: {
                    Image(systemName: "person.crop.circle")
                        .accessibilityLabel("Hesap")
                }
            }
        }
    }

    @ViewBuilder
    private func screen(for role: UserRole) -> some View {
        switch role {
        case .customer:
            OnlineCardsView()
        case .cashier:
            OnlineDeskView()
        case .admin:
            OnlineAdminView()
        }
    }
}
