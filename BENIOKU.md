# KO Sanal Pil

zVirtualBattery'nin yerine geçen, Windows 10 için sanal pil. PC'ye "prizde, %100 dolu" görünen
bir pil ekler. Microsoft'un açık kaynak **Simulated Battery** sürücüsünü kullanır. Oyuna veya
oyun dosyalarına hiçbir şekilde dokunmaz.

## 1) Paketi bir kez derleyin (ücretsiz, ~5 dakika)

Derleme Windows sürücü araçları gerektirdiği için GitHub'ın ücretsiz derleme makinesini kullanıyoruz:

1. github.com'da ücretsiz bir hesap açın, sağ üstteki **+ → New repository** ile yeni bir depo oluşturun
   (adı `ko-sanal-pil` olabilir, **Private** seçebilirsiniz).
2. Depo sayfasında **uploading an existing file** bağlantısına tıklayın ve bu klasörün **içindekileri**
   (`.github` klasörü dahil) sürükleyip bırakın, **Commit changes** deyin.
   - `.github` klasörü gizli görünüyorsa: Dosya Gezgini → Görünüm → Gizli öğeler.
3. Üstteki **Actions** sekmesine girin. "KO Sanal Pil - Derle" çalışmaya başlamış olacak
   (başlamadıysa soldan seçip **Run workflow** deyin).
4. Yeşil tik çıkınca çalışmanın içine girin, en altta **Artifacts → KO-Sanal-Pil** dosyasını indirin.

Bu zip'i bir kez indirmeniz yeterli, 8 PC'ye de aynı paket kurulur.

## 2) Her mini PC'ye kurulum

1. **BIOS'ta Secure Boot'u kapatın** (açılışta F2/DEL → Security/Boot → Secure Boot: Disabled).
2. Zip'i açın, `KO-Sanal-Pil` klasöründeki **Kur.bat**'a sağ tıklayın → **Yönetici olarak çalıştır**.
   - İlk çalıştırmada Windows test modu açılır ve yeniden başlatma ister.
3. Yeniden başladıktan sonra **Kur.bat**'ı tekrar yönetici olarak çalıştırın → sürücü kurulur.
4. **Durum.bat** ile kontrol edin. Görev çubuğunda pil simgesi görünmeli.

## Kaldırma

**Kaldir.bat** → yönetici olarak çalıştır. Sanal pili, sürücüyü ve sertifikayı siler. İsterseniz test modunu da kapatır.

## Bilmeniz gerekenler

- **Test modu:** Sürücü Microsoft imzalı olmadığı için Windows'un test imzalama modunda çalışır.
  Masaüstünün sağ altında "Test Modu" yazısı çıkar, bu normaldir.
- **Önce 1 PC'de deneyin:** Bazı oyun koruma sistemleri test modunda oyunu açmayı reddedebilir.
  8 PC'ye kurmadan önce bir tanesinde oyunu açıp uzak bağlantıyla deneyin.
- **BitLocker / cihaz şifrelemesi** açıksa, kurulum betiği bir sonraki açılış için korumayı otomatik olarak askıya alır,
  böylece kurtarma anahtarı sorulmaz.
- **Test modu istemiyorsanız:** Sürücünün Microsoft tarafından imzalanması gerekir. Bunun için bir EV kod imzalama
  sertifikası alıp Microsoft Partner Center'da "attestation signing" yaptırmak gerekir (yıllık ücretli).
