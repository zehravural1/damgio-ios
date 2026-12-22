# Hafta 8 — Uçtan uca test, erişilebilirlik, performans

| Plan maddesi | Yapılan | Dosyalar |
|---|---|---|
| Uçtan uca test | Kasiyer damga ekler, müşteri görür, işletme sahibi geçmişte görür ve yeni işletme ekler. Kısıtlı ve kayıtsız kasiyer denenir. Damga, ödül, yetki ve kod kuralları birim testlerinde. | `DamgioUITests/Hafta08UITests.swift`, `DamgioTests/StampCardServiceTests.swift` |
| Erişilebilirlik | Damga durumu VoiceOver'da tek cümle, işlem sonucu sesli okunur, "+" düğmeleri etiketli, yeşil metin daha okunaklı, "Hareketi Azalt" ayarına uyulur. | `Views/StampProgressView.swift`, `Views/FeedbackBanner.swift` |
| Performans | QR görseli bellekte saklanır, kart araması ilk sonuçta durur, geçmişte kartlar tek sorguda gelir. | `Services/QRCodeGenerator.swift`, `Services/StampCardService.swift`, `Views/StampEventHistoryView.swift` |

## Bulunan ve düzeltilen hatalar

- Programın damga hedefi düşürülünce hedefi doldurmuş kartlar kilitleniyordu: ne damga eklenebiliyor ne ödül kullanılabiliyordu. Artık ödül otomatik veriliyor (`testHedefDusunceKartKilitlenmez`).
- "damgio." başlığının VoiceOver için uygun bir etiketi yoktu.

## Ölçümler (GitHub Actions, iPhone simülatörü)

| Ölçüm | Sonuç |
|---|---|
| 1000 kart içinde kodla arama, ortalama | 0,82 ms |
| QR görselini ilk kez üretme | 247 ms |
| Aynı QR'ı bellekten alma | 0,012 ms |

Sanal Mac yavaş olduğu için süreler gerçek cihazda farklı olur.

## Testleri çalıştırma

Xcode'da `Damgio.xcodeproj` → Product → Test (⌘U). Her push'ta GitHub Actions da çalıştırır.

Tarayıcı prototipi: `Preview/dashboard_week8.html`

## Erişilebilirlik denetimi sonucu

Etiketsiz öğe kalmadı. Denetimin iyileştirme önerileri (9. hafta): çok büyük yazı boyutunda bazı metinler kesilebilir, bölüm başlıkları ve ikincil gri yazılarda kontrast sınırda.

## Sınırlar

- NFC, kamera ve VoiceOver gerçek iPhone'da henüz denenmedi.
