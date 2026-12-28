# AERION · 0.1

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
for suite in touch flight campaign contracts; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless -s "../tests/$suite.gd"
done
```

Kariyer testi oyun fiziğini kullanarak örnek uçaklar ve otomatik kumanda girdileriyle rotaları uçar. Sözleşme testi her hedefin üzerine konumlanarak eylem, teslim ve ödül mantığını denetler. Donanımda FPS, ses, ısınma, sürücü ve kurulum testleri ayrıca yapılmalıdır.
