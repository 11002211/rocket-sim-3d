# AERION · 0.2

Godot 4.8 ve Blender ile çevrimdışı 3B uçuş oyunu. İlk hedef MatePad 12 X, ikinci hedef Windows x64. Bu dal önceki roket simülatörü dosyalarından bağımsızdır.

## Çalıştırma

Godot 4.8 ile `game/project.godot` dosyasını açıp F5'e basın. Model pakette hazır. Tekrar üretmek için proje kökünde Blender 4.3 ile `blender -b -t 4 -P airframe.py` çalıştırın. Oyunda ağ ve Google hizmetleri kullanılmaz.

Windows için `game` dizininde `godot --headless --export-release Windows /tmp/Aerion.exe` kullanın. Android export için Godot sürümüyle eşleşen şablon, JDK ve Android SDK gerekir. Android profili imzasız ARM64 paket üretir. APK'yı kurmadan önce zipalign ve apksigner ile hizalayıp imzalayın. Özel anahtarlar repoya dahil edilmedi.

## Uçuş

Sağ çubuk yukarı tırmanış, aşağı dalış, yatay yön yatış sağlar. Sol sürgü gazı ayarlar. Kalkış tam gaz başlar. İlk seferde sağ çubuğu yarım yukarı tutun. Flap düşük hızda kaldırmayı ve sürüklemeyi artırır. Fren gazı keser. Jetleri hızlandırmak için tekerlekleri toplayın. Halkaya giderken üst satırdaki yön ve mesafeyi izleyin. Sözleşmelerde yük veya fotoğraf düğmesi sarıyken basın. Boşluk gaz keser, Shift / Ctrl gazı değiştirir, WASD veya oklar kumanda, C kamera, F flap, G jet iniş takımı, B görev eylemi, Esc duraklatmadır.

Kariyerde 16 görev var. Filo ekranından uçak satın alın. Atölye geliştirmeleri filoya ortaktır. 96 sözleşme 12 görev tipinin sekiz bölgede farklı hedefler ve koşullarla üretilen sürümleridir. Bölgeyi Sözleşmeler ekranının sağ üst köşesinde değiştirin. Serbest uçuşta bölge Ayarlar'dan seçilir. Mesafe ödülü için duraklatıp Uçuşu bitir seçeneğini kullanın.

## Testler

Testleri oyun profilinden ayrı bir geçici dizinde çalıştırın. Örneğin Linux üzerinde game dizininde:

```sh
for suite in revision touch flight campaign contracts; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless -s "../tests/$suite.gd"
done
```

Kariyer testi oyun fiziğini kullanarak örnek uçaklar ve otomatik kumanda girdileriyle rotaları uçar. Sözleşme testi her hedefin üzerine konumlanarak eylem, teslim ve ödül mantığını denetler. Donanımda FPS, ses, ısınma, sürücü ve kurulum testleri ayrıca yapılmalıdır.

## 0.2

Android paket kimliği `org.aerion.airfield`. İlk alfa ile yan yana kurulur. Yeni profilde isteğe bağlı Kuzgun başlangıcı ilk üç kariyer görevini tamamlanmış sayar. Önceki cihazdan veri okumaz. Filo listesindeki satırlar ücretsiz önizleme açar. Satın alma ikinci bir onay gerektirir. Boya uygulama başına ücretlidir. Atölyede motorun adına dokununca bir sonraki aşama önizlenir.

Sekiz uçakta farklı gövde ve kanat geometrileri kullanılır. Bazı parçalar ortaktır. Kaldırma kaybı zamanla büyür, hava akışı düzelince azalır. İkazlar hız, stall, arazi, takım, yük, yakıt, motor ve yatış durumlarına bağlıdır. Enkazın hareketi çarpma hızını kullanır. Düşük enerjili darbeler, su ve yakıtsız araçlar farklı efektler alır. Kaza tekrarı yaklaşma uçuşunu gösterir.

Türkçe uyarı kayıtları ve Blender geometrileri projeye dahildir. Anahtarlar ve kişisel kaynak kayıtları depoya konmaz. Bu bir uçuş oyunudur. Performans ve kumanda ayarları fiziksel aygıtta ayrıca kontrol edilmelidir.
