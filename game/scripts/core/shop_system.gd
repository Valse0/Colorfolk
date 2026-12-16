extends Node
class_name ShopSystem

## Colorfolk - Shop System
## Integrates Coin System and Skin System for in-game purchases

const SHOP_FILE = "user://shop.dat"

## Shop categories
enum ShopCategory {
	SKINS = 0,
	JOKERS = 1,
	COINS = 2,
	STAR_BOOSTS = 3
}

## Shop item
class ShopItem:
	var id: String = ""
	var category: int = ShopCategory.SKINS
	var name: String = ""
	var description: String = ""
	var price: int = 0
	var icon: String = ""
	var purchasable: bool = true
	var joker_type: int = -1
	var skin_id: int = -1
	var coin_amount: int = 0
	var star_boost_amount: int = 0

## Shop inventory
class ShopInventory:
	var items: Array[ShopItem] = []
	var featured: Array[String] = []  # Featured item IDs
	var daily_deals: Array[String] = []  # Daily deal item IDs
	var last_daily_refresh: int = 0

func _ready() -> void:
	pass

## Initialize shop
static func initialize_shop() -> ShopInventory:
	var shop = ShopInventory.new()
	shop.items = _create_default_shop_items()
	shop.featured = _get_featured_items()
	shop.daily_deals = _get_daily_deals()
	shop.last_daily_refresh = _get_today_timestamp()
	return shop

## Create default shop items
static func _create_default_shop_items() -> Array[ShopItem]:
	var items = []
	
	# Skin shop items
	for skin in SkinSystem.SKIN_DEFINITIONS:
		if not skin.unlocked:
			var item = ShopItem.new()
			item.id = "skin_%d" % skin.id
			item.category = ShopCategory.SKINS
			item.name = skin.name
			item.description = skin.description
			item.price = skin.price
			item.icon = skin.headpiece
			item.purchasable = true
			item.skin_id = skin.id
			items.append(item)
	
	# Joker shop items
	for type in Jokers.JokerType:
		var def = Jokers.JOKER_DEFINITIONS[type]
		var item = ShopItem.new()
		item.id = "joker_%d" % type
		item.category = ShopCategory.JOKERS
		item.name = def.name
		item.description = def.description
		item.price = _get_joker_price(type)
		item.icon = def.icon
		item.purchasable = true
		item.joker_type = type
		items.append(item)
	
	# Coin packs
	var coin_packs = [
		{id: "coins_small", name: "Small Coin Pack", description: "500 coins", price: 100, amount: 500, icon: "coin_small"},
		{id: "coins_medium", name: "Medium Coin Pack", description: "1200 coins", price: 200, amount: 1200, icon: "coin_medium"},
		{id: "coins_large", name: "Large Coin Pack", description: "3000 coins", price: 400, amount: 3000, icon: "coin_large"},
		{id: "coins_mega", name: "Mega Coin Pack", description: "10000 coins", price: 1000, amount: 10000, icon: "coin_mega"},
	]
	
	for pack in coin_packs:
		var item = ShopItem.new()
		item.id = pack.id
		item.category = ShopCategory.COINS
		item.name = pack.name
		item.description = pack.description
		item.price = pack.price
		item.icon = pack.icon
		item.purchasable = true
		item.coin_amount = pack.amount
		items.append(item)
	
	# Star boosts
	var star_boosts = [
		{id: "star_boost_1", name: "Star Boost x1", description: "Earn +1 extra star on next level", price: 50, amount: 1, icon: "star_boost_1"},
		{id: "star_boost_3", name: "Star Boost x3", description: "Earn +3 extra stars on next level", price: 120, amount: 3, icon: "star_boost_3"},
		{id: "star_boost_5", name: "Star Boost x5", description: "Earn +5 extra stars on next level", price: 180, amount: 5, icon: "star_boost_5"},
	]
	
	for boost in star_boosts:
		var item = ShopItem.new()
		item.id = boost.id
		item.category = ShopCategory.STAR_BOOSTS
		item.name = boost.name
		item.description = boost.description
		item.price = boost.price
		item.icon = boost.icon
		item.purchasable = true
		item.star_boost_amount = boost.amount
		items.append(item)
	
	return items

static func _get_joker_price(type: int) -> int:
	var prices = {
		0: 200,  # EK_BANK
		1: 300,  # CAGIR
		2: 400,  # PARTI
		3: 200   # GOZCU
	}
	return prices.get(type, 200)

static func _get_featured_items() -> Array[String]:
	return ["skin_9", "skin_10", "joker_2", "coins_medium"]

static func _get_daily_deals() -> Array[String]:
	return ["coins_small", "joker_0", "skin_13"]

static func _get_today_timestamp() -> int:
	var now = Time.get_unix_time_from_system()
	return (now / 86400) * 86400

## Purchase item
static func purchase_item(item_id: String) -> Dictionary:
	var shop = _load_shop()
	var item = _find_item(shop, item_id)
	
	if not item:
		return {"success": false, "error": "Item not found"}
	
	if not item.purchasable:
		return {"success": false, "error": "Item not purchasable"}
	
	var save = SaveSystem.load_game()
	var coins = save.statistics.get("coins", 0)
	
	if coins < item.price:
		return {"success": false, "error": "Not enough coins"}
	
	# Process purchase
	save.statistics.coins -= item.price
	save.statistics.total_spent = save.statistics.get("total_spent", 0) + item.price
	
	var success = false
	var result = {}
	
	match item.category:
		ShopCategory.SKINS:
			result = SkinSystem.buy_skin(item.skin_id)
			success = result.success
			if success:
				CoinSystem.add_coins(0, "skin_purchase")  # Already handled in SkinSystem
		
		ShopCategory.JOKERS:
			if CoinSystem.spend_coins(item.price, "joker_purchase"):
				var save2 = SaveSystem.load_game()
				save2.jokers_owned[str(item.joker_type)] = save2.jokers_owned.get(str(item.joker_type), 0) + 1
				SaveSystem.save_game(save2)
				success = true
		
		ShopCategory.COINS:
			if CoinSystem.spend_coins(item.price, "coin_pack"):
				CoinSystem.add_coins(item.coin_amount, "coin_pack_purchase")
				success = true
		
		ShopCategory.STAR_BOOSTS:
			if CoinSystem.spend_coins(item.price, "star_boost"):
				# Add star boost to inventory
				var save2 = SaveSystem.load_game()
				save2.statistics.star_boosts = save2.statistics.get("star_boosts", 0) + item.star_boost_amount
				SaveSystem.save_game(save2)
				success = true
	
	if success:
		SaveSystem.save_game(save)
		return {"success": true, "item": item}
	
	return {"success": false, "error": "Purchase failed"}

static func _find_item(shop: ShopInventory, item_id: String) -> ShopItem:
	for item in shop.items:
		if item.id == item_id:
			return item
	return null

static func _load_shop() -> ShopInventory:
	var file = FileAccess.open("user://shop.dat", FileAccess.READ)
	if not file:
		return initialize_shop()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return initialize_shop()
	
	var shop = ShopInventory.new()
	shop.items = data.get("items", [])
	shop.featured = data.get("featured", [])
	shop.daily_deals = data.get("daily_deals", [])
	shop.last_daily_refresh = data.get("last_daily_refresh", 0)
	return shop

static func _save_shop(shop: ShopInventory) -> void:
	var file = FileAccess.open("user://shop.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save shop")
		return
	
	var dict = {
		"items": shop.items,
		"featured": shop.featured,
		"daily_deals": shop.daily_deals,
		"last_daily_refresh": shop.last_daily_refresh
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

## Get items by category
static func get_items_by_category(category: int) -> Array[ShopItem]:
	var shop = _load_shop()
	var result = []
	for item in shop.items:
		if item.category == category:
			result.append(item)
	return result

## Get featured items
static func get_featured_items() -> Array[ShopItem]:
	var shop = _load_shop()
	var result = []
	for id in shop.featured:
		var item = _find_item(shop, id)
		if item:
			result.append(item)
	return result

## Get daily deals
static func get_daily_deals() -> Array[ShopItem]:
	var shop = _load_shop()
	var today = _get_today_timestamp()
	
	if shop.last_daily_refresh != today:
		# Refresh daily deals
		shop.daily_deals = _get_daily_deals()
		shop.last_daily_refresh = today
		_save_shop(shop)
	
	var result = []
	for id in shop.daily_deals:
		var item = _find_item(shop, id)
		if item:
			result.append(item)
	return result

## Refresh daily deals
static func refresh_daily_deals() -> void:
	var shop = _load_shop()
	shop.daily_deals = _get_daily_deals()
	shop.last_daily_refresh = _get_today_timestamp()
	_save_shop(shop)