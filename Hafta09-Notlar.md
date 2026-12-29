# Hafta 9 — Sunucu entegrasyonu ve son cila

| Konu | Yapılan | Dosyalar |
|---|---|---|
| Portal API ana sürümde | `feature/week7` dalında kalan sunucu modu (JWT giriş, müşteri kartları, QR ile damga, kasa) güncel uygulamayla birleştirildi. Çevrimdışı demo aynen duruyor. | `Services/API/`, `Models/API/`, `Views/Online/` |
| Yönetici ekranı | Tüm müşteri kartları (`GET /api/v1/stampcards`), arama ve toplamlar; yönetici ayrıca kasayı açabilir. | `Views/Online/OnlineAdminView.swift` |
| Oturum | Süresi dolan oturumda ve sunucuya ulaşılamadığında açıklama görünür; bağlantı gelince aynı oturumla devam edilir. | `Services/API/AuthStore.swift` |
| Müşteri ve kasa | Kart detayı açılınca damga sayısı yenilenir, hazır ödül görünür. Kasiyer ödül vermeden önce onaylar. | `Views/Online/OnlineCardsView.swift`, `Views/Online/OnlineDeskView.swift` |
| Kontrast ve büyük yazı | 8. hafta denetiminin önerileri: daha koyu ikincil yazı ve düğmeler, okunaklı bölüm başlıkları, büyük yazıda alt alta dizilen satırlar. | `Views/DamgioTheme.swift`, `Views/StampProgressView.swift` |
| Uygulama ikonu | Portalın tasarım renkleriyle ikon; sürüm 0.9. | `IOS/Assets.xcassets` |

## Bulunan ve düzeltilen hatalar

- `https://ornek.com/12` gibi yabancı bir QR, 12 numaralı müşteri kartı sanılıyordu (`testQRIcerikleri`).
- Yerel `http://` sunucusuna izin veren ayar projede yoktu; sunucu modu bağlanamazdı (`IOS/Info.plist`).
- Demo hesap şifreleri artık yalnızca geliştirme sürümünde bulunur.

## Testler

GitHub Actions her push'ta gerçek Damgio Portal'ı PostgreSQL ile başlatır ve uygulamayı simülatörde ona karşı dener (`DamgioUITests/Hafta09UITests.swift`):

- Müşteri QR adresiyle damga alır, ikinci denemede soğuma uyarısı görür, uygulama yeniden açılınca oturumu sürer.
- Kasiyer müşteriyi arar, damga ekler, ödülü verir; yönetici kartları listede görür.
- Sunucu kapalıyken anlaşılır mesaj çıkar; büyük yazı boyutunda müşteri ekranları açılır.

Sunucusuz birim testleri: `DamgioTests/APIClientTests.swift`.

## Çalıştırma

1. `damgio-portal` klasöründe `docker compose up -d`, migration, ardından `dotnet run --project src/Damgio.Web --launch-profile http` (ayrıntı portal README'sinde).
2. `Damgio.xcodeproj` dosyasını aç, simülatör seç, Run.
3. **Sunucuya bağlan** → demo hesaplardan birine dokun → **Giriş yap**.

Simülatörde kamera yoktur; damga almak için şu adresi yapıştır:
`http://localhost:5282/s/kadikoy-damgio-cafe/tap?k=damgio-tokmak-secret-2026`

Gerçek iPhone'da giriş ekranındaki sunucu simgesinden Mac'in yerel IP adresini yaz.

## Video akışı (yaklaşık 5 dk)

| Süre | Ekran | Anlatılacak |
|---|---|---|
| 0:00–0:30 | Açılış | Uygulama artık web portalıyla aynı sunucuyu kullanıyor; çevrimdışı demo da duruyor. |
| 0:30–1:45 | Müşteri | Giriş, QR adresiyle damga alma, hemen ikinci deneme ve soğuma uyarısı, kart detayı ve geçmiş. |
| 1:45–2:50 | Kasiyer | Müşteriyi arama, kart ekranı, damga ekleme. Az önce damga alındıysa düğme geri sayar. |
| 2:50–3:30 | Yönetici | Tüm Kartlar, arama; aynı kartı web panelinde gösterme. |
| 3:30–4:10 | Erişilebilirlik | Ayarlar'dan yazıyı büyütüp Kartlarım ekranını açma. |
| 4:10–5:00 | GitHub Actions | Testlerin gerçek sunucuya karşı çalıştığı ekran ve kapanış. |

## Sınırlar

- İşletme, program ve kasiyer yetkisi düzenleme sunucu modunda yoktur; portal API'sinde bu uçlar bulunmadığı için web panelinden yapılır.
- NFC, kamera ve VoiceOver gerçek iPhone'da henüz denenmedi.
