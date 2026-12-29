import SwiftUI

struct LoginView: View {
    @State private var email = ""
    @State private var password = ""

    private var canContinue: Bool {
        email.contains("@") &&
        email.contains(".") &&
        !password.isEmpty
    }

    var body: some View {
        ScrollView {
            form
        }
        .defaultScrollAnchor(.center)
        .navigationTitle("Giriş")
    }

    private var form: some View {
        VStack(spacing: 20) {
            Text("damgio.")
                .font(.largeTitle)
                .fontWeight(.bold)
                .accessibilityLabel("Damgio")

            Text("Hesabına giriş yap")
                .font(.title2)

            TextField("E-posta adresi", text: $email)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            SecureField("Şifre", text: $password)
                .textFieldStyle(.roundedBorder)

            NavigationLink(
    destination: RoleSelectionView(
        customerEmail: email.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).lowercased()
    )
) {
                Text("Devam et")
                    .frame(maxWidth: .infinity)
            }
            .damgioProminent()
            .disabled(!canContinue)

            Text("Demo hesaplar — Müşteri: demo@damgio.app · Kasiyer: kasa@damgio.app · Kısıtlı kasiyer: stajyer@damgio.app (şifre herhangi)")
                .font(.caption)
                .foregroundStyle(Color.damgioSecondary)
                .multilineTextAlignment(.center)

            Text("Bu sürümde giriş ekranı demo amaçlıdır. Gerçek hesap doğrulaması yapılmaz.")
                .font(.caption)
                .foregroundStyle(Color.damgioSecondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}
