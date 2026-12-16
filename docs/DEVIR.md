# DEVIR NOTU (Claude → Nemotron 3 Ultra)

Bu dosya, ajanlar arasında iş devri içindir. **Her işe başlarken en üste yeni bir "Oturum" bölümü ekle:** ne yapıldı, ne yapılacak, nelere dokunma. Son oturum en üstte.

---

## Oturum 2026-12-16 — Android APK derleme sorunu çözüldü (Claude)

### Durum
- `main` dalında CI yeşil: Actions çalışması #124 (commit `e6d45be`).
- APK üretiliyor ve `colorfolk-apk` adıyla artifact olarak yükleniyor (~27 MB).
- CI doğruluyor: zip bütünlüğü, paket adı `com.colorfolk.game`, `native-code: arm64-v8a`, `lib/arm64-v8a/libgodot_android.so`, APK imzası (v2/v3).

### APK sorununun gerçek kök nedeni
Godot 4.5.2'nin Android export doğrulaması (`has_valid_project_configuration`), proje ayarı `rendering/textures/vram_compression/import_etc2_astc` kapalıysa **hata metni vermeden** `valid=false` döndürüyor. Log'daki `Cannot export project with preset "Android" due to configuration errors:` satırının altı bu yüzden boştu. SDK/NDK/Build Tools sürümleriyle ilgisi yoktu.
Çözüm: `game/project.godot` içine `textures/vram_compression/import_etc2_astc=true`.

### Yapılan diğer düzeltmeler
- `game/scenes/test/test_scene.tscn`: `script = ExtResource(...)` düğüm başlığının `[...]` içine yazılmıştı (geçersiz). Script'ler düğümlere bağlanmadığı için `RoadManager/HouseManager/CharacterMultiMesh` `null` geliyordu → `character_material`, `house_completed_visual`, `create_road` Nil hataları. Ayrıca geçersiz `Sky.uniform_color` kaldırıldı.
- `character_multi_mesh.gd`: `MultiMesh.instance_count` en son ayarlanmalı (`transform_format` ve `use_colors` önce).
- `test_main.gd`: `Array[Vector2]` dönüş tipi için tipli dizi.
- `project.godot`: geçersiz `rendering_method`/`driver/driver_name` anahtarları `renderer/rendering_method="mobile"` yapıldı.
- Export preset: `package/signed=true` (imzasız debug APK kurulamaz), yalnızca `arm64-v8a`.
- Workflow sadeleştirildi: kullanılmayan Gradle şablon kurulumu, proje içi şablon kopyası ve keystore kopyası kaldırıldı. Testler artık logda `SCRIPT ERROR`/`Parse Error` görürse **başarısız** oluyor (önceden Godot çıkış kodu 0 verdiği için hatalar gizleniyordu).

### Bilinen sorunlar (DÜZELTİLMEDİ — M1 yolunda yüklenmiyorlar)
`godot --check-only` ile bulunan derleme hataları. Test sahnesi bu dosyaları yüklemiyor, bu yüzden CI testleri geçiyor; ama **export logunda görünüyor** ve CI'da `GDScript errors` uyarısı olarak listeleniyor. Bunlar M2+ için yazılmış, hiç derlenmemiş kodlar:

| Dosya | İlk hata |
|---|---|
| `scripts/core/save_system.gd` | `statistics` sözlüğünde tırnaksız anahtarlar (`total_moves: 0`); ayrıca `class_name SaveSystem` bir Node ama her yerden statik çağrılıyor (`SaveSystem.load_game()`). Karar gerek: tamamen `static` yap veya autoload'a çevir. |
| `scripts/audio/sound_manager.gd` | `play_stream`/`stop_bus` statik değil; çağrılar statik |
| `scripts/core/achievement_system.gd`, `daily_rewards.gd`, `jokers.gd`, `monetization.gd`, `powerup_system.gd`, `skin_system.gd`, `tutorial_system.gd` | `static` sonrası `func`/`var` beklenıyor (muhtemelen `static class`/`static const`) |
| `scripts/core/analytics.gd` | enum'da tekrarlanan ad `LEVEL_COMPLETE` |
| `scripts/core/coin_system.gd`, `notification_system.gd` | aynı isimde iki fonksiyon (`get_balance`, `get_unread_count`) |
| `scripts/core/door_house.gd` | `Dictionary` döndüren fonksiyondan `null` dönülüyor |
| `scripts/core/hand_holding.gd`, `simulation_extensions.gd`, `simulation_test.gd` | `/` işleci/yorum satırı sözdizimi hatası |
| `scripts/core/hooded_group.gd`, `solver_test.gd`, `scripts/test/simulation_test.gd`, `scripts/test/solver_test.gd`, `scripts/ui/level_editor.gd` | tanımsız tanımlayıcılar (iç sınıf alanları `var` ile bildirilmemiş) |
| `scripts/core/leaderboard.gd` | `for` döngü sözdizimi |
| `scripts/core/level_generator_m2.gd` | satır sonu/virgül sözdizimi |
| `scripts/core/m2_level_data.gd` | `class_name M2LevelData` global bir sınıfı gizliyor, `base_level` tanımsız |
| `scripts/core/shop_system.gd`, `scripts/ui/shop.gd`, `scripts/ui/main.gd`, `scripts/test/level_validator_test.gd` | yukarıdaki dosyaların bozuk olmasından zincirleme hata |
| `scripts/test/integration_test.gd` | `quit()` çağrısı `SceneTree` olmayan bir sınıfta |
| `scripts/test/solver_test.gd` | `solve()` çağrısı fazla argüman |
| `scripts/ui/daily_rewards_ui.gd` | C tarzı `?:` üçlü işleç (GDScript'te `a if c else b`) |
| `scripts/ui/main_menu.gd`, `scripts/visual/house_animations.gd` | girinti hatası |
| `scripts/ui/level_progression.gd`, `scripts/ui/settings_menu.gd` | `SaveSystem`/`SoundManager` statik çağrıları, `SettingsData` tipi |
| `scripts/visual/particle_effects.gd` | `GpuParticles3D` → doğru ad `GPUParticles3D` |

Yerel kontrol (Godot 4.5.2 kuruluysa, proje klasöründe):
`for f in $(find scripts -name '*.gd'); do godot --headless --path . --check-only -s res://$f 2>&1 | grep -E "SCRIPT ERROR|Parse Error"; done`

### Nemotron için kurallar
- Bir dosyayı düzeltince CI'da `GDScript errors` uyarısındaki sayı düşmeli; hedef 0. Sıfır olunca "Report GDScript errors" adımını engelleyici (başarısız eden) yap.
- Test sahnesini ve CI doğrulamalarını gevşetme. Hataları gizleme.
- Değişiklikler doğrudan `main`'e gider (kullanıcı dal açılmasını istemiyor). Her değişiklikten sonra Actions çalışmasını izle.
- Oyun kuralları için `docs/PLAN.md` ve `Kullanici-notu.md` (kullanıcının notu geçerlidir: sekme 5 yuva, evlerde kapasite sayıları, 5–10+ kişilik gruplar).

### Sıradaki işler (öncelik sırasıyla)
1. Kullanıcı APK'yı cihazda test edecek. Sonra Claude'a **Blender ile grafik geliştirme** görevi verilecek (`game/assets/blender/*.py` betikleri glb üretiyor).
2. `docs/PLAN.md` güncellemesi: sekme 5 yuva, ev numaraları, grup boyutları, web + Android + Huawei AppGallery yayını.
3. Monetizasyon planı: Huawei AppGallery'de Google Play Billing/AdMob yok; HMS IAP/Ads Kit gerekir, hazır Godot HMS eklentisi bulunamadı. Web (itch.io) için ayrı akış.
4. Yukarıdaki bilinen sorunların temizlenmesi.
