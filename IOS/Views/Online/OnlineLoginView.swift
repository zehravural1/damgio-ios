import SwiftUI

/// Damgio Portal API'sine gerçek giriş (POST /api/v1/auth/token → JWT).
@MainActor
struct OnlineLoginView: View {
    @Environment(AuthStore.self) private var auth

    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showSettings = false

    private var canSubmit: Bool {
        email.contains("@") && !password.isEmpty && !isLoading
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 6) {
                    Text("damgio.")
                        .font(.largeTitle.bold())
                        .accessibilityLabel("Damgio")
                    Text("Sunucu hesabınla giriş yap")
                        .foregroundStyle(Color.damgioSecondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            Section(title: "Hesap") {
                TextField("E-posta", text: $email)
                    .keyboardType(.emailAddress)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                SecureField("Şifre", text: $password)
                    .textContentType(.password)
                    .onSubmit { Task { await submit() } }
            }

            if let notice = auth.notice {
                Section {
                    Label(notice, systemImage: "info.circle")
                    if auth.canRetryRestore {
                        Button("Tekrar dene") { Task { await auth.restore() } }
                    }
                }
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Color.damgioRed)
                }
            }

            Section {
                Button {
                    Task { await submit() }
                } label: {
                    HStack {
                        Spacer()
                        if isLoading {
                            ProgressView()
                        } else {
                            Text("Giriş yap").fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(!canSubmit)
            }

            #if DEBUG
            Section {
                ForEach(APIConfig.demoAccounts, id: \.email) { account in
                    Button {
                        email = account.email
                        password = account.password
                        errorMessage = nil
                    } label: {
                        LabeledContent(account.title, value: account.email)
                    }
                }
            } header: {
                SectionTitle("Demo hesaplar (portal seed)")
            } footer: {
                Text("Sunucu: \(APIConfig.baseURLString)")
            }
            #endif
        }
        .navigationTitle("Giriş")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "server.rack")
                }
                .accessibilityLabel("Sunucu ayarları")
            }
        }
        .sheet(isPresented: $showSettings) {
            ServerSettingsView()
        }
    }

    private func submit() async {
        guard canSubmit else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await auth.signIn(email: email, password: password)
            password = ""
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Sunucu adresini değiştirme ve bağlantıyı test etme.
@MainActor
struct ServerSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var address = APIConfig.baseURLString
    @State private var status: String?
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("http://localhost:5282", text: $address)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    SectionTitle("Portal adresi")
                } footer: {
                    Text("Simülatör: http://localhost:5282 · Gerçek iPhone: Mac'in yerel IP adresi (ör. http://192.168.1.20:5282). Portal `dotnet run --urls http://0.0.0.0:5282` ile başlatılmalı.")
                }

                Section {
                    Button {
                        Task { await test() }
                    } label: {
                        if isTesting { ProgressView() } else { Text("Bağlantıyı test et") }
                    }
                    if let status {
                        Text(status).font(.footnote)
                    }
                }
            }
            .navigationTitle("Sunucu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        APIConfig.baseURLString = address
                        dismiss()
                    }
                }
            }
        }
    }

    /// Token olmadan /auth/me çağrılır: 401 gelmesi sunucunun ayakta olduğunu gösterir.
    private func test() async {
        isTesting = true
        defer { isTesting = false }

        let client = APIClient(token: nil, baseURL: URL(string: address.trimmingCharacters(in: .whitespacesAndNewlines)))
        do {
            _ = try await client.me()
            status = "✅ Sunucu yanıt verdi."
        } catch APIError.unauthorized {
            status = "✅ Sunucu çalışıyor (giriş gerekli)."
        } catch {
            status = "❌ \(error.localizedDescription)"
        }
    }
}
