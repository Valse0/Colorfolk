extends Resource
class_name ColorfolkPalette

## Colorfolk - Renk Paleti
## Her renk: (karakter rengi, ev çatısı rengi, pencere ışığı rengi, soluk versiyon)

@export_group("Renkler (HSL -> sRGB)")

## Ana 8 renk - her biri net ayırılabilir
@export var colors: Array[Dictionary] = [
	{
		"name": "Kırmızı",
		"hue": 0.0,
		"character": Color(0.95, 0.25, 0.25),
		"roof": Color(0.85, 0.15, 0.15),
		"window_lit": Color(1.0, 0.6, 0.3),
		"faded": Color(0.45, 0.35, 0.35),
		"symbol": "ponpon"
	},
	{
		"name": "Turuncu",
		"hue": 30.0 / 360.0,
		"character": Color(0.98, 0.55, 0.15),
		"roof": Color(0.9, 0.45, 0.1),
		"window_lit": Color(1.0, 0.75, 0.3),
		"faded": Color(0.5, 0.4, 0.3),
		"symbol": "kep"
	},
	{
		"name": "Sarı",
		"hue": 55.0 / 360.0,
		"character": Color(0.98, 0.85, 0.15),
		"roof": Color(0.9, 0.75, 0.1),
		"window_lit": Color(1.0, 0.95, 0.4),
		"faded": Color(0.5, 0.48, 0.3),
		"symbol": "yaprak"
	},
	{
		"name": "Yeşil",
		"hue": 120.0 / 360.0,
		"character": Color(0.2, 0.75, 0.3),
		"roof": Color(0.15, 0.6, 0.2),
		"window_lit": Color(0.4, 1.0, 0.5),
		"faded": Color(0.3, 0.45, 0.35),
		"symbol": "bere"
	},
	{
		"name": "Mavi",
		"hue": 210.0 / 360.0,
		"character": Color(0.2, 0.55, 0.95),
		"roof": Color(0.15, 0.4, 0.85),
		"window_lit": Color(0.4, 0.7, 1.0),
		"faded": Color(0.3, 0.38, 0.5),
		"symbol": "anten"
	},
	{
		"name": "Mor",
		"hue": 270.0 / 360.0,
		"character": Color(0.65, 0.3, 0.9),
		"roof": Color(0.5, 0.2, 0.8),
		"window_lit": Color(0.8, 0.5, 1.0),
		"faded": Color(0.4, 0.35, 0.5),
		"symbol": "kristal"
	},
	{
		"name": "Pembe",
		"hue": 320.0 / 360.0,
		"character": Color(0.95, 0.4, 0.7),
		"roof": Color(0.85, 0.3, 0.6),
		"window_lit": Color(1.0, 0.6, 0.85),
		"faded": Color(0.5, 0.38, 0.45),
		"symbol": "kalp"
	},
	{
		"name": "Cyan",
		"hue": 180.0 / 360.0,
		"character": Color(0.15, 0.75, 0.85),
		"roof": Color(0.1, 0.6, 0.75),
		"window_lit": Color(0.3, 0.95, 1.0),
		"faded": Color(0.3, 0.45, 0.5),
		"symbol": "damla"
	}
]

## Renk indeksine göre karakter rengini al
func get_character_color(index: int) -> Color:
	var idx = index % colors.size()
	return colors[idx].character

## Renk indeksine göre ev çatısı rengini al
func get_roof_color(index: int) -> Color:
	var idx = index % colors.size()
	return colors[idx].roof

## Renk indeksine göre pencere ışığı rengini al
func get_window_lit_color(index: int) -> Color:
	var idx = index % colors.size()
	return colors[idx].window_lit

## Renk indeksine göre soluk rengi al
func get_faded_color(index: int) -> Color:
	var idx = index % colors.size()
	return colors[idx].faded

## Renk indeksine göre sembolü al
func get_symbol(index: int) -> String:
	var idx = index % colors.size()
	return colors[idx].symbol

## Tüm renkleri al (UI için)
func get_all_colors() -> Array[Dictionary]:
	return colors.duplicate()

## Rastgele renk indeksi al
func get_random_index() -> int:
	return randi() % colors.size()
