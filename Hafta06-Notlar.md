# Hafta 6 — StampEvent geçmişi, kasiyer yetkileri, QR ile kart bulma

Plan belgesindeki 6. hafta maddeleri ve karşılıkları:

| Plan maddesi | Yapılan | Dosyalar |
|---|---|---|
| StampEvent geçmişi | `StampEvent` modeli (StampCard N–1). Her damga ve ödül işlemi kaydediliyor: tür, zaman, işlemi yapan kişi, işlemden sonraki damga sayısı. Filtreli geçmiş ekranı (Tümü / Damga / Ödül); kart, işletme veya tüm sistem bazında gösterim. | `Models/StampEvent.swift`, `Views/StampEventHistoryView.swift`, `Services/StampCardService.swift` |
| Kasiyer yetki ekranları | `ShopMember` modeli (Shop N–1). İşletme sahibi kasiyer ekler, şubeye bağlar, aktif/pasif yapar, üç yetkiyi ayrı ayrı açıp kapatır (damga ekleme, ödül kullandırma, geçmişi görme). Kasiyer paneli yetkiye göre açılıyor, yetki yoksa buton kilitli görünüyor; servis katmanı da ayrıca kontrol ediyor. Kasiyer yalnızca kendi şubesinin kartlarını görüyor. | `Models/ShopMember.swift`, `Views/CashierPermissionsView.swift`, `Views/CashierHomeView.swift`, `Views/CashierCardDetailView.swift`, `Views/CashierStampView.swift` |
| QR okuma ile kart bulma | Her karta benzersiz kod (`DMG-…`). Müşteri kart detayında QR görüntüleniyor (Core Image). Kasiyer kamerayla okutuyor (AVFoundation) ya da kodu elle giriyor; kart bulunursa doğrudan işlem ekranı açılıyor. Başka şubenin kartı ve bulunamayan kod için hata mesajı var. | `Services/QRCodeGenerator.swift`, `Views/QRScannerView.swift`, `Views/CashierFindCardView.swift`, `Views/CustomerCardDetailView.swift` |

Ek düzeltme: `DashboardView` içindeki `StampCardListView()` çağrısı, init `customerEmail` istediği için derlenmiyordu. `StampCardListView` artık e-posta verilmezse tüm kartları gösteriyor.

## Xcode'da yapılacaklar

1. Yeni dosyaları Xcode projesine ekle (File → Add Files…, "Copy items if needed" kapalı, target işaretli).
2. Target → Info → **Privacy - Camera Usage Description** (`NSCameraUsageDescription`) ekle:
   "Müşteri kartındaki QR kodu okumak için kamera kullanılır." Bu yoksa uygulama kamerayı açarken kapanır.
3. Model değiştiği için simülatörde uygulamayı silip yeniden kur (eski veriler `SampleDataLoader` ile tamamlanıyor ama temiz kurulum demo için daha güvenli).

## Demo hesapları

| E-posta | Rol seçimi | Ne görür |
|---|---|---|
| demo@damgio.app | Müşteri | Zehra'nın kartı, QR kodu (DMG-1001), geçmişi |
| kasa@damgio.app | Kasiyer | Tüm yetkiler açık |
| stajyer@damgio.app | Kasiyer | Sadece damga ekleyebilir; ödül ve geçmiş kilitli |
| başka herhangi bir e-posta | Kasiyer | "Kasiyer yetkin yok" ekranı |
| herhangi bir e-posta | İşletme Sahibi | Yönetim paneli + Kasiyer Yetkileri + İşlem Geçmişi |

Şifre alanına herhangi bir şey yazılabilir. Mert'in kartı (DMG-1002) 9/10 damgada: tek damgayla ödül kazanma anını göstermek için.

## Video çekim senaryosu (yaklaşık 3–4 dk)

Simülatörde kamera olmadığı için QR okumayı iki şekilde göster: simülatörde kodu elle gir; mümkünse gerçek iPhone'da bir telefondan diğerinin QR'ını okut (ya da QR'ı bilgisayar ekranında açıp iPhone ile okut).

| # | Süre | Ekran | Ne söylenir / gösterilir |
|---|---|---|---|
| 1 | 0:00–0:20 | Xcode + plan belgesi | "6. hafta: StampEvent geçmişi, kasiyer yetkileri, QR ile kart bulma." Yeni dosyaları proje gezgininde kısaca göster. |
| 2 | 0:20–0:50 | Müşteri (demo@damgio.app) | Sadakat Kartlarım → karta dokun → QR kod + DMG-1001 + "Geçmişim" listesi. |
| 3 | 0:50–1:30 | İşletme Sahibi → Kasiyer Yetkileri | Ayşe: tüm yetkiler açık; Can: sadece damga. Can'ı aç, yetkileri göster. + ile yeni kasiyer eklemeyi dene: geçersiz e-posta ve kayıtlı e-posta uyarılarını göster. |
| 4 | 1:30–2:20 | Kasiyer (kasa@damgio.app) | Panelde "Yetkilerin" bölümü → QR ile Kart Bul → (cihazda) kamerayla okut / (simülatörde) DMG-1001 yaz → kart açılır → Damga ekle → Son işlemler'de yeni kayıt belirir. |
| 5 | 2:20–2:45 | Kasiyer, Mert'in kartı | DMG-1002 → Damga ekle → "Ödül kazanıldı" uyarısı → Ödülü kullan → kart 0/10'a döner. |
| 6 | 2:45–3:15 | Kısıtlı kasiyer (stajyer@damgio.app) | Ödül butonu ve İşlem Geçmişi kilitli. Sonra rastgele bir e-postayla kasiyer girişi → "Kasiyer yetkin yok". |
| 7 | 3:15–3:40 | İşletme Sahibi → İşlem Geçmişi | Az önceki tüm hareketler; Damga / Ödül filtresi. Hatalı kod (ör. DMG-9999) → "kart bulunamadı" mesajı. |
| 8 | 3:40–4:00 | — | Kapanış: 7. hafta planı (NFC veya QR akışının cilası, bildirim/geri bildirim UX). |

Çekim ipuçları: Simülatörde `File → Record Screen` (veya `xcrun simctl io booted recordVideo hafta6.mov`). Çekimden önce uygulamayı silip yeniden kur ki damga sayıları senaryodaki gibi başlasın.
