extends RefCounted
class_name Simulation

## Colorfolk - Oyun Simülasyonu (Mantık Katmanı)
## Bu sınıf PURE LOGIC'tir - hiçbir görsel referansı yoktur.
## Sonuç anında hesaplanır, animasyon arkadan yetişir (PLAN.md kuralı).

signal simulation_step_completed(step_data)
signal group_arrived_at_house(group_id, house_id, characters_placed)
signal group_returned_to_bank(group_id, remaining_count)
signal house_completed(house_id)
signal level_completed()
signal level_failed()

@export var level_data: Resource

## Simülasyon durumu
var road_groups: Array[Dictionary] = []  # Yoldaki gruplar (max 3 sıra)
var bank_groups: Array[Dictionary] = []  # Banktaki gruplar (max bank_slots)
var upcoming_groups: Array[Dictionary] = []  # Sıradaki gruplar
var houses: Array[Dictionary] = []  # Evler: {id, cells, color_index, filled_cells, completed}
var current_lap_progress: float = 0.0  # 0.0 - 1.0 arası tur ilerlemesi

## Sabitler
const MAX_ROAD_GROUPS = 3
const LAP_DURATION = 2.0  # Saniye cinsinden bir tur süresi (görsel için, mantık anında)

func initialize(level: Resource) -> void:
	level_data = level
	road_groups.clear()
	bank_groups.clear()
	upcoming_groups.clear()
	houses.clear()
	
	# Evleri kopyala
	for house_data in level.houses:
		var house = house_data.duplicate(true)
		house.filled_cells = 0
		house.completed = false
		houses.append(house)
	
	# İlk grupları yola yerleştir (ilk 3)
	var initial_count = min(MAX_ROAD_GROUPS, level.initial_groups.size())
	for i in range(initial_count):
		var group = level.initial_groups[i].duplicate()
		group.id = i
		group.position_on_road = 0.0  # 0.0 - 1.0 arası yol üzerindeki pozisyon
		group.lap_progress = 0.0
		road_groups.append(group)
	
	# Kalanları upcoming'e koy
	for i in range(initial_count, level.initial_groups.size()):
		upcoming_groups.append(level.initial_groups[i].duplicate())
	
	# upcoming_groups'e de level.upcoming_groups ekle
	for group in level.upcoming_groups:
		upcoming_groups.append(group.duplicate())

func get_road_groups() -> Array[Dictionary]:
	return road_groups.duplicate()

func get_bank_groups() -> Array[Dictionary]:
	return bank_groups.duplicate()

func get_upcoming_groups() -> Array[Dictionary]:
	return upcoming_groups.duplicate()

func get_houses() -> Array[Dictionary]:
	return houses.duplicate()

## Ana simülasyon adımı - bir grup gönderildiğinde çağrılır
func send_group(road_index: int) -> bool:
	if road_index < 0 or road_index >= road_groups.size():
		return false
	
	var group = road_groups[road_index]
	road_groups.remove_at(road_index)
	
	# Grubu turuna gönder
	var result = _process_group_lap(group)
	
	# Eğer grup tamamen yerleşmediyse banka git
	if result.remaining > 0:
		if bank_groups.size() < level_data.bank_slots:
			var bank_group = group.duplicate()
			bank_group.remaining = result.remaining
			bank_groups.append(bank_group)
			group_returned_to_bank.emit(group.id, result.remaining)
		else:
			# Bank dolu - kaybetme kontrolü sonra yapılacak
			pass
	
	# Yoldaki boşluğu doldur (upcoming'den veya banktan)
	_fill_road_gap()
	
	# Kazanma/kaybetme kontrolü
	_check_win_loss()
	
	return true

## Banktan grup gönder
func send_bank_group(bank_index: int) -> bool:
	if bank_index < 0 or bank_index >= bank_groups.size():
		return false
	
	var group = bank_groups[bank_index]
	bank_groups.remove_at(bank_index)
	
	# Yola ekle (sona)
	group.position_on_road = 0.0
	group.lap_progress = 0.0
	road_groups.append(group)
	
	var result = _process_group_lap(group)
	
	if result.remaining > 0:
		if bank_groups.size() < level_data.bank_slots:
			var bank_group = group.duplicate()
			bank_group.remaining = result.remaining
			bank_groups.append(bank_group)
			group_returned_to_bank.emit(group.id, result.remaining)
	
	_check_win_loss()
	return true

## Grubun bir turunu işle - KURAL 6, 7, 8, 9
## Grup yolda tam bir tur atar, her yol pozisyonunda (görüş noktasında) içeri bakar.
## Her görüş noktasından en fazla 1 kişi yerleşebilir ("bir kişi ayrılıp o eve girer").
func _process_group_lap(group: Dictionary) -> Dictionary:
	var color_index = group.color_index
	var count = group.count
	if group.has("remaining") and group.remaining > 0:
		count = group.remaining
	var remaining = count
	var placed_in_houses = []
	
	# Yol üzerindeki her görüş noktasını kontrol et (kural 6: her görüş noktasından içeri dik bakar)
	for road_pos in level_data.road_path:
		if remaining <= 0:
			break
		
		# Bu pozisyondan görünen evleri bul (çizgi boyunca içeri bakış)
		var visible_houses = _get_visible_houses_from_road(road_pos)
		
		for house in visible_houses:
			if remaining <= 0:
				break
			
			# Kural 6: İlk dolmamış ev kendi rengindeyse girer
			if house.color_index == color_index and not house.completed:
				# Kural 7: Her görüş noktasından en fazla 1 kişi yerleşir
				# "bir kişi ayrılıp o eve girer"
				var capacity = house.cells.size()
				var space_left = capacity - house.filled_cells
				var entering = min(1, remaining, space_left)
				
				house.filled_cells += entering
				remaining -= entering
				placed_in_houses.append({"house_id": house.id, "count": entering})
				
				# Ev tamamlandı mı?
				if house.filled_cells >= capacity:
					house.completed = true
					house_completed.emit(house.id)
				
				# Kural 6: İlk uygun evde girince diğer evlerin arkasına bakılmaz
				break
	
	return {
		"remaining": remaining,
		"placed": placed_in_houses,
		"group_id": group.id
	}

## Yol pozisyonu için içeri doğru çizgiyi al (Tint Town tarzı)
## Her yol pozisyonundan ızgara boyuna/kabonuna doğru bir çizgi çeker
func _get_line_for_road_pos(road_pos: Vector2i) -> Array[Vector2i]:
	var line = []
	var x = road_pos.x
	var y = road_pos.y
	var w = level_data.grid_size.x
	var h = level_data.grid_size.y
	
	# Yol ızgaranın kenarında - hangi kenarda?
	if y == 0:  # Üst kenar, aşağı bak
		for d in range(h):
			line.append(Vector2i(x, d))
	elif x == w - 1:  # Sağ kenar, sola bak
		for d in range(w):
			line.append(Vector2i(w - 1 - d, y))
	elif y == h - 1:  # Alt kenar, yukarı bak
		for d in range(h):
			line.append(Vector2i(x, h - 1 - d))
	elif x == 0:  # Sol kenar, sağa bak
		for d in range(w):
			line.append(Vector2i(d, y))
	
	return line

## Yol pozisyonundan görünen evleri bul (çizgi boyunca, en yakın önce)
func _get_visible_houses_from_road(road_pos: Vector2i) -> Array[Dictionary]:
	var visible = []
	var line = _get_line_for_road_pos(road_pos)
	
	# Çizgi üzerindeki her hücreyi sırayla kontrol et (yol hücresi hariç)
	for cell in line:
		if cell == road_pos:
			continue  # Yol hücresi kendisini atla
		
		# Bu hücrede ev var mı?
		for house in houses:
			for house_cell in house.cells:
				if house_cell == cell:
					visible.append(house)
					break
			if visible and visible[-1] == house:
				break
	
	# Aynı ev birden fazla hücrede görünebilir, unique yap
	var unique = []
	var seen = []
	for h in visible:
		if h.id not in seen:
			unique.append(h)
			seen.append(h.id)
	
	return unique

## Yoldaki boşluğu doldur
func _fill_road_gap() -> void:
	while road_groups.size() < MAX_ROAD_GROUPS and upcoming_groups.size() > 0:
		var group = upcoming_groups.pop_front()
		group.id = road_groups.size() + bank_groups.size() + upcoming_groups.size()
		group.position_on_road = 0.0
		group.lap_progress = 0.0
		road_groups.append(group)

## Kazanma/kaybetme kontrolü
func _check_win_loss() -> void:
	# Kazanma: Tüm evler tamamlandı
	var all_completed = true
	for house in houses:
		if not house.completed:
			all_completed = false
			break
	
	if all_completed:
		level_completed.emit()
		return
	
	# Kaybetme: Bank dolu, yol boş, banktaki hiçbir grup kimseyi yerleştiremiyor (Kural 11)
	if road_groups.is_empty() and bank_groups.size() >= level_data.bank_slots:
		var any_can_place = false
		for group in bank_groups:
			if _can_group_place_any(group):
				any_can_place = true
				break
		
		if not any_can_place:
			level_failed.emit()

## Grubun herhangi bir evde yerleşip yerleşemeyeceğini kontrol et
func _can_group_place_any(group: Dictionary) -> bool:
	var color_index = group.color_index
	var count = group.count
	
	for house in houses:
		if house.color_index == color_index and not house.completed:
			var space_left = house.cells.size() - house.filled_cells
			if space_left > 0:
				return true
	
	return false

## Yıldız hesapla (Kural 13)
func calculate_stars() -> int:
	var max_bank_used = 0
	# Bu basit versiyonda bank kullanımını takip etmiyoruz, 
	# tam implementasyonda her adımda banktaki grup sayısı kaydedilecek
	return 3  # Placeholder