class_name MenuBackdrop
extends Node2D
## The menu's live school hallway, with decorative hazards and coins.

const SCROLL_FACTOR := 0.6
const ScrollingBackdrop := preload("res://scripts/world/scrolling_backdrop.gd")

const PROP_PERIOD := 2600.0
const PROP_LEAD_X := 2000.0
const COIN_PERIOD := 4200.0
const COIN_LEAD_X := 2300.0
const COIN_SPACING := 150.0
const PROP_FADE_START_X := 680.0
const PROP_FADE_END_X := 980.0
const PROP_KINDS: Array[GameConfig.HazardKind] = [
	GameConfig.HazardKind.MANHOLE,
	GameConfig.HazardKind.DEBRIS,
	GameConfig.HazardKind.SIGN,
]

var distance: float = 0.0
var scroll_speed: float = GameConfig.RUN_SPEED * SCROLL_FACTOR
var _backdrop: ScrollingBackdrop
var _props: Array[Sprite2D] = []
var _coins: Array[Sprite2D] = []
var _prop_art: Array[Texture2D] = []


func _ready() -> void:
	_backdrop = ScrollingBackdrop.new()
	_backdrop.name = "ScrollingBackdrop"
	add_child(_backdrop)
	_backdrop.set_zone(GameConfig.Zone.SCHOOL, true)
	_backdrop.set_distance(distance)
	for kind in PROP_KINDS:
		_prop_art.append(load(String(GameConfig.HAZARD_DATA[kind]["texture"])) as Texture2D)
	for i in 4:
		var prop := Sprite2D.new()
		add_child(prop)
		_props.append(prop)
	var coin_texture := load(String(GameConfig.ITEM_DATA[GameConfig.ItemKind.COIN]["texture"])) as Texture2D
	for i in 3 * GameConfig.COIN_RUN_MIN:
		var coin := Sprite2D.new()
		coin.texture = coin_texture
		coin.scale = Vector2(0.62, 0.62)
		coin.offset.y = -coin_texture.get_height() * 0.5
		add_child(coin)
		_coins.append(coin)
	_update_ambient_props()


func _process(delta: float) -> void:
	distance += scroll_speed * delta
	_backdrop.set_distance(distance)
	_update_ambient_props()


## Reuse the decorative sprites while preserving the original world-index pattern.
func _update_ambient_props() -> void:
	var first_hazard := floori(distance / PROP_PERIOD) - 1
	for slot in _props.size():
		var index := first_hazard + slot
		var kind_index := posmod(index, PROP_KINDS.size())
		var texture := _prop_art[kind_index]
		var prop := _props[slot]
		if prop.texture != texture:
			prop.texture = texture
			var art_scale := float(GameConfig.HAZARD_DATA[PROP_KINDS[kind_index]]["scale"])
			prop.scale = Vector2(art_scale, art_scale)
			prop.offset.y = -texture.get_height() * 0.5
		var x := index * PROP_PERIOD - distance + PROP_LEAD_X
		var y := GameConfig.lane_y(posmod(index, GameConfig.LANE_COUNT))
		_place_prop(prop, x, y)

	var first_coin := floori(distance / COIN_PERIOD) - 1
	for group in 3:
		var index := first_coin + group
		var start_x := index * COIN_PERIOD - distance + COIN_LEAD_X
		var lane := posmod(index + 1, GameConfig.LANE_COUNT)
		var y := GameConfig.lane_y(lane) - GameConfig.ITEM_HOVER_HEIGHT
		for coin_index in GameConfig.COIN_RUN_MIN:
			var coin := _coins[group * GameConfig.COIN_RUN_MIN + coin_index]
			_place_prop(coin, start_x + coin_index * COIN_SPACING, y)


func _place_prop(sprite: Sprite2D, x: float, y: float) -> void:
	var half_width := sprite.texture.get_width() * sprite.scale.x * 0.5
	sprite.visible = x > PROP_FADE_START_X and x - half_width < GameConfig.DESIGN_WIDTH
	if sprite.visible:
		sprite.position = Vector2(x, y)
		sprite.modulate.a = clampf(
			(x - PROP_FADE_START_X) / (PROP_FADE_END_X - PROP_FADE_START_X), 0.0, 1.0)
