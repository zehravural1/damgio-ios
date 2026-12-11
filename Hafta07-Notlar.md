# Hafta 7 — NFC okuma, QR akışının cilası, bildirim ve geri bildirim UX

Plan belgesindeki 7. hafta maddesi: *"NFC okuma (mümkünse) veya QR akışının cilası; bildirim/geri bildirim UX"*. Üç madde de yapıldı. NFC'nin gerçek cihazda çalışması için ücretli Apple Developer hesabı gerekiyor (aşağıya bak). Hesap yoksa uygulama bunu fark edip QR ve kod girişine yönlendiriyor.

| Plan maddesi | Yapılan | Dosyalar |
|---|---|---|
| NFC okuma | Core NFC ile etiketten kart kodu okuma. Etikette `damgio://card/DMG-1001` URI kaydı, metin kaydı veya düz metin olabilir; hepsi `normalizeCode` ile `DMG-1001`'e çevriliyor. İşletme sahibi kart ekranından boş bir etikete kart kodunu **yazabiliyor** (müşteriye anahtarlık vermek için). Simülatörde ve NFC olmayan cihazda buton pasif ve açıklama gösteriliyor. Hata durumları (süre doldu, birden fazla etiket, kilitli etiket, Damgio dışı etiket, izin yok) Türkçe mesajla ele alınıyor. | `Services/NFCCardService.swift`, `Views/CashierFindCardView.swift`, `Views/CashierCardDetailView.swift` |
| QR akışının cilası | Tarama ekranında köşeli çerçeve ve yönlendirme metni. Damgio kartı olmayan QR okunursa uyarı ve titreşim veriliyor, tarama sürüyor. Fener (flaş) düğmesi eklendi. Kamera izni kapalıysa "Ayarları aç" kısayolu çıkıyor. "Son okutulanlar" listesi (son 3 kart) eklendi, tek dokunuşla kart açılıyor. Kart bulunamazsa hata titreşimi veriliyor. | `Views/QRScannerView.swift`, `Views/CashierFindCardView.swift` |
| Geri bildirim UX | Kasiyer ekranındaki alert pencereleri yerine üstte kısa süre görünen banner kullanılıyor (başarılı / ödül / bilgi / hata). Damga eklendikten sonra 10 saniye içinde **"Geri al"** yapılabiliyor (son işlem, aynı kişi). Damga 10/10'u tamamladıysa ödül de geri alınıyor. Ödül kullanmadan önce onay penceresi soruluyor. Damga yuvaları kâğıt kart gibi animasyonla doluyor ve "Ödüle X damga kaldı" yazıyor. Her sonuç VoiceOver'a sesli olarak duyuruluyor. | `Views/FeedbackBanner.swift`, `Views/StampDotsView.swift`, `Views/CashierCardDetailView.swift`, `Services/StampCardService.swift` |
| Bildirimler | Müşteriye yerel bildirim gönderiliyor: damga eklendi, "ödüle 1 damga kaldı", "ödül kazandın 🎉", "afiyet olsun". Uygulama öndeyken de banner görünüyor. Müşteri kart ekranında bildirim izni durumu gösteriliyor (aç / Ayarlar'dan aç). | `Services/NotificationService.swift`, `Views/CustomerCardDetailView.swift`, `Views/StampCardListView.swift`, `DamgioApp.swift` |

Not: Gerçek sistemde müşteri bildirimi sunucudan push olarak müşterinin telefonuna gider. Bu sürümde uygulama tek cihazda çalıştığı için yerel bildirim kullanılıyor. Kasiyer damga ekleyince bildirim aynı cihazda görünüyor.

## Xcode'da yapılacaklar

1. Yeni dosyaları projeye ekle: **File → Add Files…** ("Copy items if needed" kapalı, target işaretli):
   `Services/NFCCardService.swift`, `Services/NotificationService.swift`, `Views/FeedbackBanner.swift`, `Views/StampDotsView.swift`
2. **Target → Info** bölümüne ekle:
   **Privacy - NFC Scan Usage Description** (`NFCReaderUsageDescription`): "Müşterinin Damgio etiketini okumak için NFC kullanılır."
3. **NFC (isteğe bağlı, gerçek iPhone için):** Signing & Capabilities → **+ Capability → Near Field Communication Tag Reading**.
   Bu yetenek **ücretli Apple Developer hesabı** ister. Ücretsiz (Personal Team) hesapta listede çıkmaz. O durumda bu adımı atla: uygulama derlenir, NFC düğmeleri pasif kalır ve QR akışı çalışır.
4. Bildirim için ek ayar gerekmiyor. Simülatörde de çalışıyor.
5. Model şeması değişmedi; uygulamayı silmeye gerek yok. Damga sayıları senaryodaki gibi başlasın istersen çekimden önce silip yeniden kur.

## NFC etiketi hazırlama (gerçek cihaz)

- NTAG213/215 türü boş bir etiket ya da anahtarlık yeterli.
- **Yol 1:** İşletme Sahibi → Müşteri Kartları → Zehra → **Kartı NFC etikete yaz**.
- **Yol 2:** App Store'daki ücretsiz "NFC Tools" uygulamasıyla etikete URL kaydı yaz: `damgio://card/DMG-1001`.

## Video çekim senaryosu (yaklaşık 3–4 dk)

| # | Süre | Ekran | Ne söylenir / gösterilir |
|---|---|---|---|
| 1 | 0:00–0:20 | Xcode + plan belgesi | "7. hafta: NFC okuma, QR akışının cilası, bildirim ve geri bildirim." Yeni 4 dosyayı kısaca göster. |
| 2 | 0:20–0:45 | Müşteri (demo@damgio.app) | Bildirim izni sorusuna "İzin Ver". Kartım: damga yuvaları, "Ödüle 7 damga kaldı", Bildirimler: açık. |
| 3 | 0:45–1:30 | Kasiyer (kasa@damgio.app) → Kart Okut | QR ekranı: çerçeve ve fener. Önce Damgio dışı bir QR göster: "Bu QR bir Damgio kartı değil". Sonra Zehra'nın QR'ı (simülatörde DMG-1001 yaz). |
| 4 | 1:30–2:05 | Zehra'nın kartı | Damga ekle: yuva dolar, üstte "Damga eklendi · 4/10" banner'ı çıkar ve müşteri bildirimi gelir. **Geri al**: 3/10'a döner. Tekrar ekle. |
| 5 | 2:05–2:45 | Mert'in kartı (Son okutulanlar'dan veya DMG-1002) | Damga ekle: "Ödül kazanıldı 🎉" banner'ı ve "Ödül kazandın" bildirimi. Ödülü kullan: onay penceresi, sonra "Ödül kullanıldı" ve "Afiyet olsun" bildirimi. |
| 6 | 2:45–3:20 | NFC | Gerçek iPhone varsa: Kart Okut → NFC etiketi okut → etiketi yaklaştır, kart açılır. Simülatörde: NFC düğmesi pasif ve açıklamasını göster ("mümkünse" maddesi). |
| 7 | 3:20–3:40 | Hata durumları | DMG-9999: hata titreşimi ve mesajı. Kamera izni kapalıyken "Ayarları aç" kısayolu. |
| 8 | 3:40–4:00 | — | Kapanış: 8. hafta planı (uçtan uca test, erişilebilirlik, performans). |

Çekim ipuçları: Simülatörde **File → Record Screen** (veya `xcrun simctl io booted recordVideo hafta7.mov`). Bildirim banner'ının görünmesi için müşteri girişinde izin verilmiş olmalı.

Windows'ta görmek için: `Prototype/hafta7.html` dosyasını tarayıcıda aç. Aynı akışların tarayıcı prototipi. Kamera ve NFC orada simülasyon.
