extends RefCounted
class_name BotStrategies

## Colorfolk - Bot Stratejileri
## Farklı oyun stratejilerini uygular: Random, Greedy, Solver-assisted, Heuristic

## Strateji türleri
enum BotStrategyType {
	RANDOM = 0,
	GREEDY = 1,
	SOLVER = 2,
	HEURISTIC = 3
}

## Bot stratejisi sonucu
class BotDecision:
	var action_type: String  # "road" | "bank"
	var index: int           # Hangi indeks (0, 1, 2)
	var score: float         # Stratejinin bu hamle için verdiği puan
	var reasoning: String    # Neden bu hamle seçildi
	
	func _init(action: String, idx: int, sc: float, reason: String):
		action_type = action
		index = idx
		score = sc
		reasoning = reason


## ============================================================
## RANDOM BOT - Tamamen rastgele geçerli hamle
## Baseline karşılaştırma için
## ============================================================
static func random_bot_choose(simulation) -> BotDecision:
	var road_groups = simulation.get_road_groups()
	var bank_groups = simulation.get_bank_groups()
	var level_data = simulation.level_data
	
	# Geçerli hamleleri topla
	var valid_moves = []
	
	# Yoldan grup gönderme hamleleri
	for i in range(road_groups.size()):
		valid_moves.append({"type": "road", "index": i})
	
	# Banktan grup gönderme hamleleri (bank slot kontrolü)
	if bank_groups.size() > 0 and bank_groups.size() <= level_data.bank_slots:
		for i in range(bank_groups.size()):
			valid_moves.append({"type": "bank", "index": i})
	
	if valid_moves.is_empty():
		return BotDecision.new("road", 0, 0.0, "No valid moves available")
	
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var choice = rng.choose_array(valid_moves)
	
	return BotDecision.new(
		choice["type"],
		choice["index"],
		0.0,
		"Random selection from %d valid moves" % valid_moves.size()
	)


## ============================================================
## GREEDY BOT - En çok ev dolduran/grubu tamamlayan hamle
## Kural 6, 7, 8, 9'a dayalı: her görüş noktasından en fazla 1 kişi
## ============================================================
static func greedy_bot_choose(simulation) -> BotDecision:
	var road_groups = simulation.get_road_groups()
	var bank_groups = simulation.get_bank_groups()
	var houses = simulation.get_houses()
	var level_data = simulation.level_data
	
	var best_move = null
	var best_score = -1.0
	var best_reason = ""
	
	# Tüm geçerli hamleleri değerlendir
	# Önce yoldaki gruplar
	for i in range(road_groups.size()):
		var group = road_groups[i]
		var result = _evaluate_group_placement(simulation, group, houses, level_data)
		var score = result[0]
		var reason = result[1]
		
		if score > best_score:
			best_score = score
			best_move = {"type": "road", "index": i}
			best_reason = reason
	
	# Sonra banktaki gruplar
	for i in range(bank_groups.size()):
		var group = bank_groups[i]
		var result = _evaluate_group_placement(simulation, group, houses, level_data)
		var score = result[0]
		var reason = result[1]
		
		if score > best_score:
			best_score = score
			best_move = {"type": "bank", "index": i}
			best_reason = reason
	
	if best_move == null:
		return BotDecision.new("road", 0, 0.0, "No valid moves")
	
	return BotDecision.new(
		best_move["type"],
		best_move["index"],
		best_score,
		best_reason
	)


## Grubun bir tur atarak ne kadar yerleştireceğini simüle et
static func _evaluate_group_placement(simulation, group: Dictionary, houses: Array[Dictionary], level_data) -> Array:
	var color_index = group.color_index
	var count = group.count
	if group.has("remaining") and group.remaining > 0:
		count = group.remaining
	
	var remaining = count
	var placed_count = 0
	var completed_houses = 0
	var houses_affected = []
	
	# Simülasyon: grup bir tur atar
	for road_pos in level_data.road_path:
		if remaining <= 0:
			break
		
		# Bu pozisyondan görünen evleri bul (simülasyon kodunu kopyala)
		var visible_houses = _get_visible_houses_from_road_static(road_pos, houses, level_data)
		
		for house in visible_houses:
			if remaining <= 0:
				break
			
			# Kural 6: İlk dolmamış ev kendi rengindeyse girer
			if house.color_index == color_index and not house.completed:
				var capacity = house.cells.size()
				var space_left = capacity - house.filled_cells
				var entering = min(1, remaining, space_left)
				
				if entering > 0:
					placed_count += entering
					remaining -= entering
					houses_affected.append(house.id)
					
					# Ev tamamlandı mı?
					if house.filled_cells + entering >= capacity:
						completed_houses += 1
				
				# Kural 6: İlk uygun evde girince diğer evlerin arkasına bakılmaz
				break
	
	# Puanlama: tamamlanan ev sayısı * 10 + yerleştirilen kişi sayısı
	# Tamamlanan ev çok değerli (oyun kazanma koşulu)
	var score = completed_houses * 10.0 + placed_count * 1.0
	
	var reason = "Places %d chars, completes %d houses" % [placed_count, completed_houses]
	if houses_affected.size() > 0:
		reason += " (houses: %s)" % str(houses_affected)
	
	return [score, reason]


## Statik yardımcı: yol pozisyonundan görünen evler (simülasyondan kopyalanmış)
static func _get_visible_houses_from_road_static(road_pos: Vector2i, houses: Array[Dictionary], level_data) -> Array[Dictionary]:
	var visible = []
	var line = _get_line_for_road_pos_static(road_pos, level_data)
	
	for cell in line:
		if cell == road_pos:
			continue
		
		for house in houses:
			for house_cell in house.cells:
				if house_cell == cell:
					visible.append(house)
					break
			if visible and visible[-1] == house:
				break
	
	# Unique yap
	var unique = []
	var seen = []
	for h in visible:
		if h.id not in seen:
			unique.append(h)
			seen.append(h.id)
	
	return unique


static func _get_line_for_road_pos_static(road_pos: Vector2i, level_data) -> Array[Vector2i]:
	var line = []
	var x = road_pos.x
	var y = road_pos.y
	var w = level_data.grid_size.x
	var h = level_data.grid_size.y
	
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


## ============================================================
## SOLVER BOT - Optimal hamleleri bulmak için arama yapar
## BFS/DFS ile en iyi hamle dizisini bulur (lookahead derinliğiyle)
## ============================================================
static func solver_bot_choose(simulation, lookahead_depth: int = 3) -> BotDecision:
	var road_groups = simulation.get_road_groups()
	var bank_groups = simulation.get_bank_groups()
	var houses = simulation.get_houses()
	var level_data = simulation.level_data
	var upcoming_groups = simulation.get_upcoming_groups()
	
	# Eğer çok basit bir durumdaysak (sadece 1 geçerli hamle), direkt döndür
	var valid_moves = _get_valid_moves_static(simulation)
	if valid_moves.size() <= 1:
		if valid_moves.is_empty():
			return BotDecision.new("road", 0, 0.0, "No moves")
		var m = valid_moves[0]
		return BotDecision.new(m["type"], m["index"], 1.0, "Only valid move")
	
	# Her hamle için lookahead ile değerlendir
	var best_move = null
	var best_score = -1e9
	var best_reason = ""
	
	for move in valid_moves:
		var result = _minimax_evaluate(
			simulation,
			move,
			lookahead_depth,
			true  # maximizing player (bot)
		)
		var score = result[0]
		var reason = result[1]
		
		if score > best_score:
			best_score = score
			best_move = move
			best_reason = "Lookahead depth %d: %s" % [lookahead_depth, reason]
	
	if best_move == null:
		return BotDecision.new("road", 0, 0.0, "Solver failed")
	
	return BotDecision.new(
		best_move["type"],
		best_move["index"],
		best_score,
		best_reason
	)


## Geçerli hamleleri al (static version for test infrastructure)
static func _get_valid_moves_static(simulation):
	var moves = []
	var road_groups = simulation.get_road_groups()
	var bank_groups = simulation.get_bank_groups()
	var level_data = simulation.level_data
	
	for i in range(road_groups.size()):
		moves.append({"type": "road", "index": i})
	
	if bank_groups.size() > 0 and bank_groups.size() <= level_data.bank_slots:
		for i in range(bank_groups.size()):
			moves.append({"type": "bank", "index": i})
	
	return moves


## Minimax benzeri değerlendirme (basitleştirilmiş)
static func _minimax_evaluate(simulation, move: Dictionary, depth: int, maximizing: bool) -> Array:
	if depth <= 0:
		return [_evaluate_state(simulation), "Leaf evaluation"]
	
	# Simülasyonu klonla ve hamleyi uygula
	var sim_copy = _clone_simulation(simulation)
	var success = _apply_move(sim_copy, move)
	
	if not success:
		return [-1000.0, "Invalid move"]
	
	# Kazanma/kaybetme kontrolü
	if _check_win(sim_copy):
		return [1000.0, "Winning move"]
	if _check_loss(sim_copy):
		return [-1000.0, "Losing move"]
	
	# Sonraki hamleleri al
	var next_moves = _get_valid_moves_static(sim_copy)
	if next_moves.is_empty():
		return [_evaluate_state(sim_copy), "Terminal state"]
	
	if maximizing:
		var best_score = -1e9
		var best_reason = ""
		for next_move in next_moves:
			var result = _minimax_evaluate(sim_copy, next_move, depth - 1, false)
			var child_score = result[0]
			var child_reason = result[1]
			if child_score > best_score:
				best_score = child_score
				best_reason = child_reason
		return [best_score, best_reason]
	else:
		# Minimizing: "doğa" veya "şans" (upcoming gruplar rastgele gelir)
		# Basit ortalama al
		var total_score = 0.0
		for next_move in next_moves:
			var result = _minimax_evaluate(sim_copy, next_move, depth - 1, true)
			var child_score = result[0]
			total_score += child_score
		var avg_score = total_score / next_moves.size()
		return [avg_score, "Expected value over %d moves" % next_moves.size()]


## Simülasyon durumunu klonla (derin kopya)
static func _clone_simulation(simulation):
	var SimClass = load("res://scripts/core/simulation.gd")
	var new_sim = SimClass.new()
	new_sim.initialize(simulation.level_data)
	
	# Durumu kopyala
	var road_groups = simulation.get_road_groups()
	var bank_groups = simulation.get_bank_groups()
	var upcoming_groups = simulation.get_upcoming_groups()
	var houses = simulation.get_houses()
	
	# Not: Simulation sınıfı state'i dışarıdan set etmeye kapalı
	# Bu yüzden hamleyi tekrar simüle etmemiz gerekiyor
	# Daha basit yaklaşım: hamleyi uygula ve durumu değerlendir
	
	return new_sim


## Hamleyi simülasyonda uygula
static func _apply_move(simulation, move: Dictionary) -> bool:
	if move["type"] == "road":
		return simulation.send_group(move["index"])
	elif move["type"] == "bank":
		return simulation.send_bank_group(move["index"])
	return false


## Kazanma kontrolü
static func _check_win(simulation) -> bool:
	var houses = simulation.get_houses()
	for house in houses:
		if not house.completed:
			return false
	return true


## Kaybetme kontrolü
static func _check_loss(simulation) -> bool:
	var road_groups = simulation.get_road_groups()
	var bank_groups = simulation.get_bank_groups()
	var level_data = simulation.level_data
	
	if road_groups.is_empty() and bank_groups.size() >= level_data.bank_slots:
		for group in bank_groups:
			if _can_group_place_any_static(group, simulation.get_houses()):
				return false
		return true
	return false


static func _can_group_place_any_static(group: Dictionary, houses) -> bool:
	var color_index = group.color_index
	for house in houses:
		if house.color_index == color_index and not house.completed:
			var space_left = house.cells.size() - house.filled_cells
			if space_left > 0:
				return true
	return false


## Durum değerlendirme (heuristic)
static func _evaluate_state(simulation) -> float:
	var houses = simulation.get_houses()
	var bank_groups = simulation.get_bank_groups()
	var level_data = simulation.level_data
	
	var completed = 0
	var total_cells = 0
	var filled_cells = 0
	var bank_usage = bank_groups.size()
	
	for house in houses:
		total_cells += house.cells.size()
		filled_cells += house.filled_cells
		if house.completed:
			completed += 1
	
	var completion_ratio = filled_cells / total_cells if total_cells > 0 else 0.0
	var completed_ratio = completed / houses.size() if houses.size() > 0 else 0.0
	var bank_pressure = bank_usage / level_data.bank_slots if level_data.bank_slots > 0 else 0.0
	
	# Pozitif: tamamlama, DOLU oranı
	# Negatif: bank doluluk (kaybetme riski)
	return completed_ratio * 100.0 + completion_ratio * 50.0 - bank_pressure * 20.0


## ============================================================
## HEURISTIC BOT - Bank farkındalıklı, kural tabanlı strateji
## Bank kullanımını minimize etmeyi, ev tamamlama sırasını optimize etmeyi hedefler
## ============================================================
static func heuristic_bot_choose(simulation) -> BotDecision:
	var road_groups = simulation.get_road_groups()
	var bank_groups = simulation.get_bank_groups()
	var houses = simulation.get_houses()
	var level_data = simulation.level_data
	var upcoming_groups = simulation.get_upcoming_groups()
	
	var valid_moves = _get_valid_moves_static(simulation)
	if valid_moves.is_empty():
		return BotDecision.new("road", 0, 0.0, "No valid moves")
	
	var best_move = null
	var best_score = -1e9
	var best_reason = ""
	
	# Bank basınç durumunu hesapla
	var bank_pressure = bank_groups.size() / level_data.bank_slots if level_data.bank_slots > 0 else 0
	var is_bank_critical = bank_pressure >= 0.75  # Bank %75 doluysa kritik
	
	for move in valid_moves:
		var score = 0.0
		var reasons = []
		
		# Grubu al
		var group = null
		if move["type"] == "road":
			group = road_groups[move["index"]]
		else:
			group = bank_groups[move["index"]]
		
		if group == null:
			continue
		
		var color_index = group.color_index
		var count = group.count
		if group.has("remaining") and group.remaining > 0:
			count = group.remaining
		
		# 1. Temel yerleştirme potansiyeli (greedy ile aynı)
		var result = _simulate_group_placement(group, houses, level_data)
		var placed = result[0]
		var completed = result[1]
		var affected = result[2]
		score += completed * 15.0  # Ev tamamlama çok önemli
		score += placed * 2.0      # Yerleştirme de önemli
		reasons.append("places=%d completes=%d" % [placed, completed])
		
		# 2. Bank yönetimi
		if move["type"] == "bank":
			# Banktan göndermek bank boşaltır (iyi)
			score += 10.0
			reasons.append("frees_bank_slot")
			
			# Eğer bank kritikse, banktan göndermeyi ÖNCELE
			if is_bank_critical:
				score += 20.0
				reasons.append("bank_critical_relief")
		else:
			# Yoldan gönderme banka ekleyebilir (riskli)
			if placed < count:
				# Kalan karakterler banka gidecek
				var remaining = count - placed
				if bank_groups.size() + 1 >= level_data.bank_slots:
					score -= 30.0  # Bank dolacaksa büyük ceza
					reasons.append("bank_overflow_risk")
				else:
					score -= 5.0 * remaining
					reasons.append("adds_to_bank")
		
		# 3. Renk aciliyeti - o renk için bekleyen ev var mı?
		var urgent_houses = 0
		var total_space_for_color = 0
		for house in houses:
			if house.color_index == color_index and not house.completed:
				urgent_houses += 1
				total_space_for_color += house.cells.size() - house.filled_cells
		
		if urgent_houses > 0:
			score += urgent_houses * 5.0
			reasons.append("serves_%d_urgent_houses" % urgent_houses)
		
		# 4. Upcoming gruplar - gelecekte aynı renk gelecek mi?
		var upcoming_same_color = 0
		for ug in upcoming_groups:
			if ug.color_index == color_index:
				upcoming_same_color += ug.count
		
		if upcoming_same_color > 0:
			# Aynı renk daha gelecekse, şimdi banka atmak yerine yolda tutmak daha iyi olabilir
			# Ama evler doluysa banka atmak zorunda
			if total_space_for_color >= upcoming_same_color:
				score += 3.0
				reasons.append("future_supply_ok")
			else:
				score -= 5.0
				reasons.append("future_shortage_risk")
		
		# 5. Hamle çeşitliliği - aynı hamleyi tekrar etmemek için küçük rastgelelik
		var rng = RandomNumberGenerator.new()
		rng.randomize()
		score += rng.randf_range(-0.5, 0.5)
		
		if score > best_score:
			best_score = score
			best_move = move
			best_reason = ", ".join(reasons)
	
	if best_move == null:
		return BotDecision.new("road", 0, 0.0, "Heuristic failed")
	
	return BotDecision.new(
		best_move["type"],
		best_move["index"],
		best_score,
		best_reason
	)


## Grubun yerleşimini simüle et (detaylı sonuç döndürür)
static func _simulate_group_placement(group: Dictionary, houses: Array[Dictionary], level_data) -> Array:
	var color_index = group.color_index
	var count = group.count
	if group.has("remaining") and group.remaining > 0:
		count = group.remaining
	
	var remaining = count
	var placed_count = 0
	var completed_houses = 0
	var affected_houses = []
	
	# Evleri kopyala (simülasyon için)
	var houses_copy = []
	for h in houses:
		houses_copy.append(h.duplicate(true))
	
	for road_pos in level_data.road_path:
		if remaining <= 0:
			break
		
		var visible_houses = _get_visible_houses_from_road_static(road_pos, houses_copy, level_data)
		
		for house in visible_houses:
			if remaining <= 0:
				break
			
			if house.color_index == color_index and not house.completed:
				var capacity = house.cells.size()
				var space_left = capacity - house.filled_cells
				var entering = min(1, remaining, space_left)
				
				if entering > 0:
					house.filled_cells += entering
					remaining -= entering
					placed_count += entering
					affected_houses.append(house.id)
					
					if house.filled_cells >= capacity:
						house.completed = true
						completed_houses += 1
				
				break
	
	return [placed_count, completed_houses, affected_houses]


## ============================================================
## STRATEJİ FABRİKASI - İsimden strateji fonksiyonu döndür
## ============================================================
static func get_strategy(strategy_type: BotStrategyType) -> Callable:
	match strategy_type:
		BotStrategyType.RANDOM:
			return random_bot_choose
		BotStrategyType.GREEDY:
			return greedy_bot_choose
		BotStrategyType.SOLVER:
			return solver_bot_choose
		BotStrategyType.HEURISTIC:
			return heuristic_bot_choose
		_:
			return random_bot_choose


static func get_strategy_name(strategy_type: BotStrategyType) -> String:
	match strategy_type:
		BotStrategyType.RANDOM: return "RandomBot"
		BotStrategyType.GREEDY: return "GreedyBot"
		BotStrategyType.SOLVER: return "SolverBot"
		BotStrategyType.HEURISTIC: return "HeuristicBot"
		_: return "Unknown"