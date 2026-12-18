# Hafta 8 — Damgio Portal API entegrasyonu (JWT giriş, müşteri kartları, kasa işlemleri)

Bu hafta iOS uygulaması, ekibin ortak backend'i **Damgio Portal**'a (`AslinurDemir1/damgio-portal`, ASP.NET Core) bağlandı.
Uygulama artık iki modda çalışıyor:

- **Sunucuya bağlan:** Gerçek hesapla giriş, veriler PostgreSQL'deki portal veritabanından gelir (Karar D03: web ve iOS için tek backend).
- **Çevrimdışı demo:** 1–6. haftalardaki SwiftData sürümü, olduğu gibi duruyor.

| Konu | Yapılan | Dosyalar |
|---|---|---|
| Ağ katmanı | `URLSession` + `async/await` ile `/api/v1` istemcisi. Her istekte `Authorization: Bearer` başlığı. Portal'ın standart hata gövdesi (`code`, `message`, `details`) okunup Türkçe mesaj olarak gösteriliyor. .NET tarih biçimi (7 haneli kesirli saniye) için özel tarih çözücü. | `Services/API/APIClient.swift`, `Models/API/APIModels.swift` |
| JWT giriş | `POST /api/v1/auth/token` ile e-posta + şifre. Token **Keychain**'de saklanıyor, açılışta `GET /api/v1/auth/me` ile doğrulanıyor; süresi dolmuşsa (401) oturum kendiliğinden kapanıyor. Hatalı şifre ve kilitlenme (429 `RATE_LIMITED`) mesajları sunucudan geliyor. | `Services/API/AuthStore.swift`, `Services/API/KeychainStore.swift`, `Views/Online/OnlineLoginView.swift` |
| Role göre yönlendirme | Token'daki roller (`Customer`, `Cashier`, `Admin`) okunuyor; tek rol varsa doğrudan ilgili ekran, birden fazlaysa seçim listesi açılıyor. Elle rol seçme adımı sunucu modunda yok. | `Views/Online/OnlineHomeView.swift` |
| Müşteri kartları | `GET /api/v1/me/cards` ile kartlar, damga ızgarası, ödül, soğuma bilgisi. Kart detayında kasada okutulacak QR (`damgio://card/{id}`) ve `GET /api/v1/me/cards/{id}/events` ile geçmiş. Aşağı çekerek yenileme. | `Views/Online/OnlineCardsView.swift`, `Views/Online/OnlineComponents.swift` |
| QR ile damga alma | Müşteri, kasadaki tokmak QR'ını (`/s/{slug}/tap?k=…`) okutuyor → `POST /api/v1/tap`. Kart yoksa sunucu otomatik oluşturuyor; hedefe ulaşınca ödül mesajı. Simülatörde adres elle yapıştırılabiliyor. | `Views/Online/OnlineCardsView.swift` |
| Kasa (kasiyer) | `GET /api/v1/desk/shops` ile yetkili şubeler, kart no / ad / e-posta / telefon ile arama, müşterinin QR'ını okutarak kartı doğrudan açma. Damga ekle (`…/stamp`), ödül kullandır (`…/redeem`), kart geçmişi (`…/events`). | `Views/Online/OnlineDeskView.swift` |
| Geri bildirim UX | İşlem sonrası üstte yeşil/turuncu bilgi bandı, titreşim (`sensoryFeedback`), damga ızgarasında animasyon, soğuma süresi için saniye saniye geri sayım ve kilitli buton. | `Views/Online/OnlineComponents.swift`, `Views/Online/OnlineDeskView.swift` |
| 7. hafta ile uyum | 7. haftada QR okuyucu yalnızca `DMG-…` kodlarını kabul ediyordu. Okuyucuya `accepts` parametresi eklendi: çevrimdışı mod yine `DMG-…` bekliyor, sunucu modunda kasiyer kart numarası QR'ını (`damgio://card/{id}`), müşteri tokmak adresini kabul ediyor; diğer QR'lar uyarıyla reddediliyor. | `Views/QRScannerView.swift`, `Views/Online/OnlineComponents.swift` |
| Sunucu ayarı | Uygulama içinden portal adresini değiştirme ve "Bağlantıyı test et". | `Views/Online/OnlineLoginView.swift`, `Services/API/APIConfig.swift` |

İş kuralları (şube üyeliği, kendi kartına işlem yasağı, 180 sn soğuma, ödül döngüsü D08) **sunucuda** uygulanıyor; uygulama
yalnızca gelen hata kodunu (`PERMISSION_DENIED`, `COOLDOWN`, `NOT_FOUND` …) kullanıcıya gösteriyor. Böylece web ve iOS aynı kurallarla çalışıyor.

## Çalıştırma

### 1. Portal'ı başlat (Mac)

```bash
cd damgio-portal
docker compose up -d                     # PostgreSQL
dotnet ef database update -p src/Damgio.Infrastructure -s src/Damgio.Web
dotnet run --project src/Damgio.Web --launch-profile http
# Gerçek iPhone ile denenecekse:
# dotnet run --project src/Damgio.Web --launch-profile http --urls http://0.0.0.0:5282
```

`http` profili kullanılmalı: iOS, geliştirme sertifikalı `https://localhost:7246` adresine güvenmez.

### 2. Xcode'da yapılacaklar

1. Yeni dosyaları projeye ekle (File → Add Files…, "Copy items if needed" kapalı, target işaretli):
   `Models/API/`, `Services/API/`, `Views/Online/` klasörleri.
2. Target → Info → **App Transport Security Settings** → **Allow Local Networking = YES**
   (`NSAppTransportSecurity` → `NSAllowsLocalNetworking`). Bu olmadan `http://` isteği engellenir.
3. Kamera izni 6. haftadan beri var (`NSCameraUsageDescription`); yoksa ekle.
4. Simülatörde adres `http://localhost:5282`. Gerçek iPhone'da giriş ekranındaki sunucu simgesinden Mac'in IP'sini yaz
   (ör. `http://192.168.1.20:5282`) ve "Bağlantıyı test et".

### Demo hesaplar (portal seed — `DbSeeder.cs`)

| E-posta | Şifre | Ne görür |
|---|---|---|
| musteri@damgio.com | Musteri123* | Kartlarım, kart QR'ı, geçmiş, QR ile damga alma |
| kasiyer@damgio.com | Kasiyer123* | Kasa: Kadıköy Damgio Cafe şubesi |
| admin@damgio.com | Admin123* | Kasa: tüm aktif şubeler |

Giriş ekranındaki "Demo hesaplar" satırlarına dokununca alanlar dolar.

Tokmak QR adresi (müşteri damga alma için):
`http://localhost:5282/s/kadikoy-damgio-cafe/tap?k=damgio-tokmak-secret-2026`
Portal'da `Shops → Details` sayfasındaki QR da aynı adresi verir.

Müşterinin ilk kartı ilk dokunmada oluşur. Program "7 Kahveye 1 İkram", soğuma süresi 180 sn.

---

## Video çekim metni (yaklaşık 5 dk)

**Hazırlık:** Portal çalışıyor, tarayıcıda `http://localhost:5282/swagger` açık. Simülatörde uygulamada açık oturum yok (gerekirse sağ üst menü → Çıkış yap).
Tokmak adresi panoya kopyalı (Simülatör → Edit → Paste ile yapıştırılır).
Soğuma süresi 180 sn olduğu için iki damga arası beklemek yerine, ikinci damgada soğuma uyarısını göstermek senaryonun parçası.
Ödül anını göstermek istersen çekimden önce portalda programın soğuma süresini 0, gereken damgayı 3 yap (`Programs → Edit`).

| # | Süre | Ekran | Ne gösterilir |
|---|---|---|---|
| 1 | 0:00–0:30 | Xcode | Giriş, yeni klasörler |
| 2 | 0:30–1:10 | Xcode + Swagger | APIClient, AuthStore, Swagger'daki uçlar |
| 3 | 1:10–1:50 | Simülatör | Açılış, sunucu ayarı, hatalı şifre, müşteri girişi |
| 4 | 1:50–2:40 | Simülatör | Müşteri: QR ile damga alma, kart detayı, geçmiş |
| 5 | 2:40–3:50 | Simülatör | Kasiyer: şube, QR/numara ile kart bulma, damga, soğuma |
| 6 | 3:50–4:30 | Simülatör + tarayıcı | Aynı veri webde; müşteri tarafında yenileme |
| 7 | 4:30–5:00 | — | Kapanış, 9. hafta |

### Konuşma metni

**1 — Giriş (0:00–0:30)** · *Xcode açık, proje gezgininde `Services/API` ve `Views/Online` klasörleri*

> Merhaba. Damgio iOS uygulamasının sekizinci hafta çalışmasını anlatacağım.
> Bu haftanın konusu, uygulamayı ekibimizin ortak backend'i olan Damgio Portal'a bağlamak.
> Altıncı haftaya kadar tüm veriler telefonun içindeki SwiftData'daydı. Artık giriş, kartlar ve kasa işlemleri ASP.NET Core ile yazdığımız Web API üzerinden, PostgreSQL veritabanından geliyor.
> Eski çevrimdışı demo da duruyor; açılış ekranından ikisini de seçebiliyoruz.

**2 — Kod ve API (0:30–1:10)** · *`APIClient.swift` açılır, sonra tarayıcıda Swagger*

> Ağ katmanı için URLSession'ı async/await ile kullandım. APIClient her isteğe JWT token'ı Bearer başlığı olarak ekliyor.
> Sunucu hata döndüğünde portalın standart hata gövdesini okuyorum: bir kod ve Türkçe bir mesaj. Kullanıcı gördüğü mesajı doğrudan sunucudan alıyor.
> *(AuthStore.swift)* Oturumu AuthStore yönetiyor. Token'ı UserDefaults yerine Keychain'de saklıyorum; uygulama açılınca auth/me ucuyla token'ın hâlâ geçerli olup olmadığını kontrol ediyorum.
> *(Swagger)* Kullandığım uçlar bunlar: auth token, müşterinin kartları ve geçmişi, tap, ve kasiyer için desk uçları. İş kuralları burada, sunucuda; uygulama sadece sonucu gösteriyor.

**3 — Giriş ekranı (1:10–1:50)** · *Simülatör*

> Uygulamayı açıyorum, "Sunucuya bağlan" diyorum.
> Sağ üstteki sunucu simgesinden adresi görebiliyorum; simülatörde localhost, gerçek telefonda Mac'in IP adresi yazılıyor. "Bağlantıyı test et": sunucu çalışıyor.
> Önce yanlış şifre deniyorum. *(musteri@damgio.com + yanlış şifre)* "E-posta veya şifre hatalı" mesajı sunucudan geldi.
> Şimdi demo müşteri hesabına dokunup doğru şifreyle giriyorum. Rol seçmeme gerek kalmadı; token'daki rol Müşteri olduğu için doğrudan "Kartlarım" ekranı açıldı.

**4 — Müşteri (1:50–2:40)**

> Bu müşterinin henüz kartı yok. Kafede kasada duran QR'ı okutarak damga alacağım.
> Sol üstteki "Damga al" butonuna basıyorum. Gerçek telefonda kamera açılıyor; simülatörde kamera olmadığı için tokmak adresini yapıştırıyorum.
> *(yapıştır → Tamam)* Yeşil bant çıktı: "1 damga eklendi, 1/7". Kart da sunucuda otomatik oluştu ve listeye geldi.
> Karta giriyorum: kasada göstereceğim QR kod ve kart numarası, damga ızgarası, ödül ve en altta geçmişim. Geçmişte işlemin kaynağı da yazıyor: NFC tokmak.
> Hemen bir daha okutmayı deniyorum… *(tekrar yapıştır)* Turuncu uyarı: soğuma süresi aktif. Bu kural sunucuda, aynı anda webde de geçerli.

**5 — Kasiyer (2:40–3:50)** · *Sağ üst menü → Çıkış yap → kasiyer@damgio.com*

> Çıkış yapıp kasiyer hesabıyla giriyorum. Bu sefer Kasa ekranı açıldı. Şube listesi sunucudan geliyor; kasiyer sadece üyesi olduğu şubeyi görüyor.
> Müşterinin QR'ını okutuyorum; simülatörde kart numarasını yazıyorum. *(numarayı yaz → Tamam)* Kart doğrudan açıldı.
> Müşterinin adı, damga sayısı ve son işlemler burada.
> "Damga ekle" diyorum. *(eğer soğuma bitmediyse)* Buton kilitli ve saniye saniye geri sayıyor, çünkü az önce müşteri damga aldı. *(bittiyse ya da soğuma 0 ise)* Damga eklendi, ızgara doldu, telefon da titreşimle geri bildirim verdi; son işlemlere "Kasa Manuel, Demo Kasiyer" satırı geldi.
> *(ödül ayarlıysa)* Hedefe ulaşınca "Ödül kazanıldı" bandı çıkıyor. Ödülü kullandır butonuyla ödül teslim ediliyor ve geçmişe yazılıyor.
> Ad ya da telefonla da arama yapılabiliyor. *(“Demo” yaz → Ara)*

**6 — Aynı veri webde (3:50–4:30)** · *Tarayıcıda `/Desk` ya da `/s/kadikoy-damgio-cafe/history`, sonra simülatör*

> Tek backend kullandığımızın kanıtı: aynı kartı web portalında açıyorum. Az önce iOS'tan eklediğim damga burada da görünüyor.
> Müşteri hesabına geri dönüp kartlar ekranını aşağı çekerek yeniliyorum; kasiyerin eklediği damga müşteriye de yansıdı.

**7 — Kapanış (4:30–5:00)**

> Özetle sekizinci haftada iOS uygulaması JWT ile gerçek giriş yapıyor, müşteri kartlarını ve geçmişini sunucudan çekiyor, QR ile damga alıyor ve kasiyer ekranı damga ve ödül işlemlerini API üzerinden yapıyor.
> Dokuzuncu haftada çevrimdışı moddaki yönetim ekranlarını da API'ye taşımayı ve uygulamanın son cilasını planlıyoruz.
> Dinlediğiniz için teşekkürler.

**Çekim ipuçları:** Simülatörde `File → Record Screen` (ya da `xcrun simctl io booted recordVideo hafta8.mov`).
Klavye görünmüyorsa `I/O → Keyboard → Toggle Software Keyboard`. Çekimden önce sağ üst menüden çıkış yap: Keychain'deki token uygulama silinse bile kalabilir.
