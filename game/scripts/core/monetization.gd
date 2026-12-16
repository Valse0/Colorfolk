extends Node
class_name Monetization

## Colorfolk - Monetization System
## Manages in-app purchases, ads, and revenue optimization

const MONETIZATION_FILE = "user://monetization.dat"

## IAP products (configured in Google Play Console)
enum IAPProduct {
	COINS_SMALL = 0,
	COINS_MEDIUM = 1,
	COINS_LARGE = 2,
	COINS_MEGA = 3,
	JOKER_EK_BANK = 4,
	JOKER_CAGIR = 5,
	JOKER_PARTI = 6,
	JOKER_GOZCU = 7,
	SKIN_GOLDEN = 10,
	SKIN_RAINBOW = 11,
	SKIN_SHADOW = 11,
	SKIN_NEON = 12,
	SKIN_PASTEL = 12,
	SKIN_RETRO = 12,
	SKIN_CYBER = 13,
	SKIN_ROYAL = 14,
	REMOVE_ADS = 20,
	STARTER_PACK = 21,
	PREMIUM_BUNDLE = 22,
	MONTHLY_PASS = 23
}

## Product definitions
static const PRODUCT_DEFINITIONS = {
	IAPProduct.COINS_SMALL: {
		product_id: "com.colorfolk.coins_small",
		name: "Small Coin Pack",
		description: "500 coins",
		price_usd: 0.99,
		price_tl: 34.99,
		coins: 500,
		type: "coins"
	},
	IAPProduct.COINS_MEDIUM: {
		product_id: "com.colorfolk.coins_medium",
		name: "Medium Coin Pack",
		description: "1200 coins",
		price_usd: 2.99,
		price_tl: 99.99,
		coins: 1200,
		type: "coins"
	},
	IAPProduct.COINS_LARGE: {
		product_id: "com.colorfolk.coins_large",
		name: "Large Coin Pack",
		description: "3000 coins",
		price_usd: 4.99,
		price_tl: 169.99,
		coins: 3000,
		type: "coins"
	},
	IAPProduct.COINS_MEGA: {
		product_id: "com.colorfolk.coins_mega",
		name: "Mega Coin Pack",
		description: "10000 coins",
		price_usd: 9.99,
		price_tl: 349.99,
		coins: 10000,
		type: "coins"
	},
	IAPProduct.JOKER_EK_BANK: {
		product_id: "com.colorfolk.joker_ek_bank",
		name: "Ek Bank Joker",
		description: "+1 Bank slot for a level",
		price_usd: 0.99,
		price_tl: 34.99,
		type: "joker"
	},
	IAPProduct.JOKER_CAGIR: {
		product_id: "com.colorfolk.joker_cagir",
		name: "Çağır Joker",
		description: "Call a group from queue",
		price_usd: 1.49,
		price_tl: 49.99,
		type: "joker"
	},
	IAPProduct.JOKER_PARTI: {
		product_id: "com.colorfolk.joker_parti",
		name: "Parti Joker",
		description: "Bank group enters from inside",
		price_usd: 1.99,
		price_tl: 69.99,
		type: "joker"
	},
	IAPProduct.JOKER_GOZCU: {
		product_id: "com.colorfolk.joker_gozcu",
		name: "Gözcü Joker",
		description: "Preview group path",
		price_usd: 0.99,
		price_tl: 34.99,
		type: "joker"
	},
	IAPProduct.SKIN_GOLDEN: {
		product_id: "com.colorfolk.skin_golden",
		name: "Golden Skin",
		description: "Shiny golden character",
		price_usd: 2.99,
		price_tl: 99.99,
		type: "skin",
		skin_id: 9
	},
	IAPProduct.SKIN_RAINBOW: {
		product_id: "com.colorfolk.skin_rainbow",
		name: "Rainbow Skin",
		description: "Shifting colors",
		price_usd: 4.99,
		price_tl: 169.99,
		type: "skin",
		skin_id: 10
	},
	IAPProduct.SKIN_SHADOW: {
		product_id: "com.colorfolk.skin_shadow",
		name: "Shadow Skin",
		description: "Dark mysterious character",
		price_usd: 2.99,
		price_tl: 99.99,
		type: "skin",
		skin_id: 11
	},
	IAPProduct.SKIN_NEON: {
		product_id: "com.colorfolk.skin_neon",
		name: "Neon Skin",
		description: "Glowing neon colors",
		price_usd: 2.99,
		price_tl: 99.99,
		type: "skin",
		skin_id: 12
	},
	IAPProduct.SKIN_PASTEL: {
		product_id: "com.colorfolk.skin_pastel",
		name: "Pastel Skin",
		description: "Soft pastel colors",
		price_usd: 1.99,
		price_tl: 69.99,
		type: "skin",
		skin_id: 13
	},
	IAPProduct.SKIN_RETRO: {
		product_id: "com.colorfolk.skin_retro",
		name: "Retro Skin",
		description: "8-bit pixel style",
		price_usd: 1.49,
		price_tl: 49.99,
		type: "skin",
		skin_id: 14
	},
	IAPProduct.SKIN_CYBER: {
		product_id: "com.colorfolk.skin_cyber",
		name: "Cyber Skin",
		description: "Futuristic cyberpunk",
		price_usd: 3.99,
		price_tl: 139.99,
		type: "skin",
		skin_id: 15
	},
	IAPProduct.SKIN_ROYAL: {
		product_id: "com.colorfolk.skin_royal",
		name: "Royal Skin",
		description: "Regal purple and gold",
		price_usd: 4.99,
		price_tl: 169.99,
		type: "skin",
		skin_id: 16
	},
	IAPProduct.REMOVE_ADS: {
		product_id: "com.colorfolk.remove_ads",
		name: "Remove Ads",
		description: "Remove all ads permanently",
		price_usd: 2.99,
		price_tl: 99.99,
		type: "permanent"
	},
	IAPProduct.STARTER_PACK: {
		product_id: "com.colorfolk.starter_pack",
		name: "Starter Pack",
		description: "Coins + Jokers + Skin",
		price_usd: 4.99,
		price_tl: 169.99,
		coins: 2000,
		jokers: [0, 1, 2],
		skin_id: 13,
		type: "bundle"
	},
	IAPProduct.PREMIUM_BUNDLE: {
		product_id: "com.colorfolk.premium_bundle",
		name: "Premium Bundle",
		description: "Coins + All Jokers + Premium Skin",
		price_usd: 9.99,
		price_tl: 349.99,
		coins: 5000,
		jokers: [0, 1, 2, 3],
		skin_id: 9,
		type: "bundle"
	},
	IAPProduct.MONTHLY_PASS: {
		product_id: "com.colorfolk.monthly_pass",
		name: "Monthly Pass",
		description: "Daily coins + Premium Joker access",
		price_usd: 4.99,
		price_tl: 169.99,
		type: "subscription"
	}
}

## Revenue tracking
class RevenueState:
	var total_revenue_usd: float = 0.0
	var total_revenue_tl: float = 0.0
	var purchases: Array[Dictionary] = []
	var iap_transactions: Array[Dictionary] = []
	var ad_revenue_usd: float = 0.0
	var ad_impressions: int = 0

func _ready() -> void:
	pass

## Initialize monetization
static func initialize() -> void:
	# Initialize Google Play Billing
	# This would be called from Main.gd or Autoload
	pass

## Process purchase
static func process_purchase(product_id: String, purchase_token: String, price_micros: int, currency: String) -> Dictionary:
	var product = _find_product(product_id)
	if not product:
		return {"success": false, "error": "Invalid product"}
	
	# Verify purchase with Google Play Billing (server-side validation recommended)
	var verified = _verify_purchase(product_id, purchase_token)
	if not verified:
		return {"success": false, "error": "Purchase verification failed"}
	
	# Record transaction
	var state = _load_revenue_state()
	var transaction = {
		product_id: product_id,
		purchase_token: purchase_token,
		price_usd: product.price_usd,
		price_tl: product.price_tl,
		currency: currency,
		timestamp: Time.get_unix_time_from_system(),
		verified: true
	}
	
	state.purchases.append(transaction)
	state.total_revenue_usd += product.price_usd
	state.total_revenue_tl += product.price_tl
	state.iap_transactions.append(transaction)
	
	_save_revenue_state(state)
	
	# Apply product effects
	_apply_product_effects(product)
	
	# Track analytics
	Analytics.track_event(Analytics.EventType.COIN_SPEND, {
		"product_id": product_id,
		"price_usd": product.price_usd
	})
	
	return {"success": true, "product": product}

## Restore purchases
static func restore_purchases() -> void:
	# Query Google Play for owned products
	# This would be implemented with Google Play Billing API
	pass

## Get product info
static func get_product_info(product_id: String) -> Dictionary:
	var product = _find_product(product_id)
	if not product:
		return {}
	
	return {
		product_id: product.product_id,
		name: product.name,
		description: product.description,
		price_usd: product.price_usd,
		price_tl: product.price_tl,
		type: product.type,
		coins: product.get("coins", 0),
		skin_id: product.get("skin_id", -1),
		jokers: product.get("jokers", [])
	}

## Get all products
static func get_all_products() -> Array[Dictionary]:
	var result = []
	for type in IAPProduct:
		var product = _find_product_by_type(type)
		if product:
			result.append({
				product_id: product.product_id,
				name: product.name,
				description: product.description,
				price_usd: product.price_usd,
				price_tl: product.price_tl,
				type: product.type
			})
	return result

## Get revenue stats
static func get_revenue_stats() -> Dictionary:
	var state = _load_revenue_state()
	return {
		total_revenue_usd: state.total_revenue_usd,
		total_revenue_tl: state.total_revenue_tl,
		total_transactions: state.purchases.size(),
		iap_transactions: state.iap_transactions.size(),
		ad_revenue_usd: state.ad_revenue_usd,
		ad_impressions: state.ad_impressions
	}

## Record ad impression
static func record_ad_impression(revenue_usd: float = 0.0) -> void:
	var state = _load_revenue_state()
	state.ad_revenue_usd += revenue_usd
	state.ad_impressions += 1
	_save_revenue_state(state)

## Get available products for shop
static func get_shop_products() -> Array[Dictionary]:
	var products = []
	for type in IAPProduct:
		var product = _find_product_by_type(type)
		if product:
			products.append(get_product_info(product.product_id))
	return products

## Private methods
static func _find_product(product_id: String) -> Dictionary:
	for type in IAPProduct:
		var product = _find_product_by_type(type)
		if product and product.product_id == product_id:
			return product
	return {}

static func _find_product_by_type(type: int) -> Dictionary:
	for key, product in PRODUCT_DEFINITIONS:
		if key == type:
			return product
	return {}

static func _verify_purchase(product_id: String, purchase_token: String) -> bool:
	# In production, verify with Google Play Billing server
	# For now, return true for testing
	return true

static func _apply_product_effects(product: Dictionary) -> void:
	match product.type:
		"coins":
			CoinSystem.add_coins(product.coins, "iap_%s" % product.product_id)
		"joker":
			# Add joker to inventory
			var save = SaveSystem.load_game()
			var key = str(product.joker_type)
			save.jokers_owned[key] = save.jokers_owned.get(key, 0) + 1
			SaveSystem.save_game(save)
		"skin":
			SkinSystem.buy_skin(product.skin_id)
		"permanent":
			# Remove ads permanently
			var save = SaveSystem.load_game()
			var settings = SaveSystem.load_settings()
			settings.no_ads = true
			SaveSystem.save_settings(settings)
			SaveSystem.save_game(save)
		"bundle":
			CoinSystem.add_coins(product.coins, "bundle_%s" % product.product_id)
			for joker in product.jokers:
				var save = SaveSystem.load_game()
				var key = str(joker)
				save.jokers_owned[key] = save.jokers_owned.get(key, 0) + 1
				SaveSystem.save_game(save)
			if product.skin_id >= 0:
				SkinSystem.buy_skin(product.skin_id)
		"subscription":
			# Monthly pass - handled by server
			pass

static func _load_revenue_state() -> RevenueState:
	var file = FileAccess.open("user://monetization.dat", FileAccess.READ)
	if not file:
		return RevenueState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return RevenueState.new()
	
	var state = RevenueState.new()
	state.total_revenue_usd = data.get("total_revenue_usd", 0.0)
	state.total_revenue_tl = data.get("total_revenue_tl", 0.0)
	state.purchases = data.get("purchases", [])
	state.iap_transactions = data.get("iap_transactions", [])
	state.ad_revenue_usd = data.get("ad_revenue_usd", 0.0)
	state.ad_impressions = data.get("ad_impressions", 0)
	return state

static func _save_revenue_state(state: RevenueState) -> void:
	var file = FileAccess.open("user://monetization.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save monetization state")
		return
	
	var dict = {
		"total_revenue_usd": state.total_revenue_usd,
		"total_revenue_tl": state.total_revenue_tl,
		"purchases": state.purchases,
		"iap_transactions": state.iap_transactions,
		"ad_revenue_usd": state.ad_revenue_usd,
		"ad_impressions": state.ad_impressions
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()

## Ad integration (AdMob)
static func initialize_ads() -> void:
	# Initialize AdMob SDK
	# Load interstitial, rewarded, and banner ads
	pass

static func show_interstitial_ad() -> void:
	# Show interstitial ad
	pass

static func show_rewarded_ad(callback: Callable) -> void:
	# Show rewarded video ad
	pass

static func show_banner_ad() -> void:
	# Show banner ad
	pass

static func hide_banner_ad() -> void:
	# Hide banner ad
	pass

## Ad revenue tracking
static func on_ad_impression(ad_type: String, revenue_usd: float) -> void:
	var state = _load_revenue_state()
	state.ad_revenue_usd += revenue_usd
	state.ad_impressions += 1
	_save_revenue_state(state)

static func _load_revenue_state() -> RevenueState:
	var file = FileAccess.open("user://monetization.dat", FileAccess.READ)
	if not file:
		return RevenueState.new()
	
	var json = file.get_as_text()
	file.close()
	
	var data = JSON.parse_string(json)
	if data.error != OK:
		return RevenueState.new()
	
	var state = RevenueState.new()
	state.total_revenue_usd = data.get("total_revenue_usd", 0.0)
	state.total_revenue_tl = data.get("total_revenue_tl", 0.0)
	state.purchases = data.get("purchases", [])
	state.iap_transactions = data.get("iap_transactions", [])
	state.ad_revenue_usd = data.get("ad_revenue_usd", 0.0)
	state.ad_impressions = data.get("ad_impressions", 0)
	return state

static func _save_revenue_state(state: RevenueState) -> void:
	var file = FileAccess.open("user://monetization.dat", FileAccess.WRITE)
	if not file:
		push_error("Could not save monetization state")
		return
	
	var dict = {
		"total_revenue_usd": state.total_revenue_usd,
		"total_revenue_tl": state.total_revenue_tl,
		"purchases": state.purchases,
		"iap_transactions": state.iap_transactions,
		"ad_revenue_usd": state.ad_revenue_usd,
		"ad_impressions": state.ad_impressions
	}
	
	var json = JSON.stringify(dict, "\t")
	file.store_string(json)
	file.close()