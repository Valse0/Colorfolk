extends Control
class_name ShopUI

## Colorfolk - Shop UI
## In-game shop interface for purchasing skins, jokers, coins, and star boosts

@onready var category_tabs = %CategoryTabs
@onready var item_grid = %ItemGrid
@onready var item_template = %ItemTemplate
@onready var back_button = %BackButton
@onready var coin_label = %CoinLabel
@onready var tab_bar = %TabBar

## Signals
signal purchase_complete(item_id: String)
signal closed

var current_category: int = ShopSystem.ShopCategory.SKINS
var current_items: Array[ShopSystem.ShopItem] = []

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	tab_bar.tab_changed.connect(_on_tab_changed)
	_refresh_coin_display()
	_switch_category(ShopSystem.ShopCategory.SKINS)

func _refresh_coin_display() -> void:
	var balance = CoinSystem.get_balance()
	coin_label.text = CoinSystem.format_amount(balance)

func _on_tab_changed(tab_index: int) -> void:
	current_category = tab_index
	_switch_category(current_category)

func _switch_category(category: int) -> void:
	current_category = category
	current_items = ShopSystem.get_items_by_category(category)
	_refresh_item_grid()

func _refresh_item_grid() -> void:
	# Clear existing items
	for child in item_grid.get_children():
		child.queue_free()
	
	for item in current_items:
		var btn = item_template.duplicate()
		btn.name = "ShopItem_%s" % item.id
		item_grid.add_child(btn)
		
		# Set item data
		_setup_item_button(btn, item)

func _setup_item_button(btn: Button, item: ShopSystem.ShopItem) -> void:
	var icon = btn.get_node("Icon")
	var name_label = btn.get_node("NameLabel")
	var price_label = btn.get_node("PriceLabel")
	var owned_label = btn.get_node("OwnedLabel")
	var purchase_button = btn.get_node("PurchaseButton")
	
	if icon:
		icon.texture = load("res://assets/ui/%s.png" % item.icon)
	
	if name_label:
		name_label.text = item.name
	
	if price_label:
		price_label.text = "%s" % CoinSystem.format_amount(item.price)
	
	# Check if owned
	var owned = false
	if item.category == ShopSystem.ShopCategory.SKINS:
		owned = SkinSystem.is_owned(item.skin_id)
	elif item.category == ShopSystem.ShopCategory.JOKERS:
		var save = SaveSystem.load_game()
		owned = save.jokers_owned.get(str(item.joker_type), 0) > 0
	
	if owned_label:
		owned_label.visible = owned
		owned_label.text = "OWNED" if owned else ""
	
	if purchase_button:
		purchase_button.disabled = owned
		purchase_button.text = "OWNED" if owned else "BUY (%s)" % CoinSystem.format_amount(item.price)
		purchase_button.pressed.connect(_on_purchase_pressed.bind(item.id))

func _on_purchase_pressed(item_id: String) -> void:
	var result = ShopSystem.purchase_item(item_id)
	
	if result.success:
		_refresh_coin_display()
		_refresh_item_grid()
		purchase_complete.emit(item_id)
	else:
		NotificationSystem.error("Purchase Failed", result.error)

func _on_back_pressed() -> void:
	closed.emit()