---
name: colorfolk-hareket
description: Colorfolk'ta (Godot) herhangi bir animasyon, geçiş veya "juice" eklerken ya da incelerken önce bunu oku. animate, choreograph ve review-animations web için yazıldı; bu dosya onları Godot'a ve oyuna uyarlar.
---

# Colorfolk hareket kuralları

`animate`, `choreograph` ve `review-animations` becerileri web (CSS, React) içindir.
Karar sırasını onlardan al, kodu Godot ile yaz. Çelişki olursa bu dosya ve `docs/PLAN.md` geçerlidir.

## Godot karşılıkları

| Beceride | Godot 4 |
|----------|---------|
| CSS transition, `element.animate()` | `create_tween()` + `tween_property()` |
| `cubic-bezier(0.23, 1, 0.32, 1)` | yaklaşık `TRANS_QUINT`, `EASE_OUT` |
| `cubic-bezier(0.77, 0, 0.175, 1)` | yaklaşık `TRANS_QUART`, `EASE_IN_OUT` |
| spring + bounce | `TRANS_SPRING` veya `TRANS_BACK`, `EASE_OUT` |
| stagger | `tween.parallel()` + `set_delay()` |
| yarıda kesme | eski tween'i `kill()` et, yenisini o anki değerden başlat |
| `transform-origin` | `Control.pivot_offset`; 3B'de modelin orijini |
| `prefers-reduced-motion` | oyun ayarı: "Az hareket" |

`pick-ui-library` gibi pakette olmayan becerilere yapılan atıfları yok say.

## Web kuralından ayrıldığımız yerler

- **Menü ve düğmeler:** becerilerdeki kurallar aynen geçerli (300 ms altı, az sekme).
- **Oyun anları** (ev dolması, bölüm sonu): zıplama, ezilip uzama ve 300 ms üstü serbest. Bu anlar oyunun ödülüdür.
- **Sık anlar** (bir kişinin eve girmesi, yürüyüş): kısa tut; oyuncunun dokunuşunu asla bekletme.
- Sonuç mantıkta anında hesaplanır, animasyon arkadan yetişir.
