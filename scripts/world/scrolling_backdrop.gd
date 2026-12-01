@tool
extends Node2D
## Repeating zone art and lane paint. Scrolling only changes node transforms.

const SKY_PARALLAX := 0.09
const FLOOR_PARALLAX := 1.0
const SCHOOL_TEXTURE := "res://assets/backgrounds/Schoolhallway.png"
const SCHOOL_BACKGROUND_TEXTURE := "res://assets/backgrounds/SchoolBackground.png"
const SCHOOL_FLOOR_SPLIT_Y := 576.0
const SCHOOL_BASE := Color("#251a29")
const HOME_SKY_TEXTURE := "res://assets/backgrounds/house_skybabackground.jpg"
const HOME_BASE := Color("#3a2216")
const LANE_COLORS: Array[Color] = [Color("#3c4757"), Color("#46536b"), Color("#4f5f7d")]
const LANE_EDGE := Color("#fff6e0")
const GROUND_TICK := Color(1.0, 1.0, 1.0, 0.85)
const TICK_PERIOD := GameConfig.GROUND_TICK_LENGTH + GameConfig.GROUND_TICK_GAP

var _zones: Dictionary = {}
var _active_zone: Node2D
var _sky: Node2D
var _interior: Node2D
var _ticks: Node2D
var _tick_texture: ImageTexture


func set_zone(zone: int, menu: bool = false) -> void:
	if not _zones.has(zone):
		_zones[zone] = _build_zone(zone, menu)
	if _active_zone != null:
		_active_zone.hide()
	_active_zone = _zones[zone]
	_sky = _active_zone.get_node("Sky")
	_interior = _active_zone.get_node("Interior")
	_ticks = _active_zone.get_node("Ticks")
	_active_zone.show()


func set_distance(distance: float) -> void:
	_sky.position.x = -fposmod(distance * SKY_PARALLAX, GameConfig.DESIGN_WIDTH)
	_interior.position.x = -fposmod(distance * FLOOR_PARALLAX, GameConfig.DESIGN_WIDTH)
	_ticks.position.x = -fposmod(distance, TICK_PERIOD)


func _build_zone(zone: int, menu: bool) -> Node2D:
	var view := GameConfig.DESIGN_SIZE
	var horizon := GameConfig.lane_y(0) - GameConfig.LANE_HALF_HEIGHT
	var zone_art := Node2D.new()
	add_child(zone_art)

	var sky_path: String
	var art_path: String
	var split: float
	var sky_height := horizon
	match zone:
		GameConfig.Zone.HOME:
			_add_rect(zone_art, Rect2(Vector2.ZERO, view), HOME_BASE)
			sky_path = HOME_SKY_TEXTURE
			art_path = "res://assets/backgrounds/house.png"
		GameConfig.Zone.STREET:
			sky_path = "res://assets/backgrounds/sky.png"
			art_path = "res://assets/backgrounds/Designer (1).png"
			split = 630.0
			sky_height = view.y
		_:
			_add_rect(zone_art, Rect2(Vector2.ZERO, view), SCHOOL_BASE)
			sky_path = SCHOOL_BACKGROUND_TEXTURE
			art_path = SCHOOL_TEXTURE
			split = SCHOOL_FLOOR_SPLIT_Y

	var sky := Node2D.new()
	sky.name = "Sky"
	zone_art.add_child(sky)
	var sky_texture := load(sky_path) as Texture2D
	_add_tiles(sky, sky_texture, Rect2(0, 0, view.x, sky_height),
		Rect2(Vector2.ZERO, sky_texture.get_size()))

	var interior := Node2D.new()
	interior.name = "Interior"
	zone_art.add_child(interior)
	var texture := load(art_path) as Texture2D
	var size_px := texture.get_size()
	if zone == GameConfig.Zone.HOME:
		split = GameConfig.HOUSE_FLOOR_SPLIT_RATIO * size_px.y
	_add_tiles(interior, texture, Rect2(0, 0, view.x, horizon),
		Rect2(0, 0, size_px.x, split))
	_add_tiles(interior, texture, Rect2(0, horizon, view.x, view.y - horizon),
		Rect2(0, split, size_px.x, size_px.y - split))

	for lane in GameConfig.LANE_COUNT:
		var top := GameConfig.lane_y(lane) - GameConfig.LANE_HALF_HEIGHT
		_add_rect(zone_art, Rect2(0, top, view.x, GameConfig.LANE_SPACING),
			Color(LANE_COLORS[lane], 0.18 if menu else 0.15))
		_add_rect(zone_art, Rect2(0, top - 1.5, view.x, 3),
			Color(LANE_EDGE, 0.55 if menu else 0.5))

	var ticks := Node2D.new()
	ticks.name = "Ticks"
	zone_art.add_child(ticks)
	if _tick_texture == null:
		var image := Image.create_empty(int(TICK_PERIOD), 4, false, Image.FORMAT_RGBA8)
		image.fill_rect(Rect2i(0, 0, int(GameConfig.GROUND_TICK_LENGTH), 4), GROUND_TICK)
		_tick_texture = ImageTexture.create_from_image(image)
	for lane in GameConfig.LANE_COUNT:
		var strip := Sprite2D.new()
		strip.texture = _tick_texture
		strip.centered = false
		strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		strip.region_enabled = true
		strip.region_rect = Rect2(0, 0, view.x + TICK_PERIOD, 4)
		strip.position.y = GameConfig.lane_y(lane) - 2.0
		ticks.add_child(strip)
	return zone_art


func _add_tiles(parent: Node2D, texture: Texture2D, destination: Rect2, source: Rect2) -> void:
	for tile in 2:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_filter_clip_enabled = true
		sprite.region_rect = source
		sprite.scale = destination.size / source.size
		sprite.position = destination.position + Vector2(tile * destination.size.x, 0.0)
		parent.add_child(sprite)


func _add_rect(parent: Node2D, rect: Rect2, color: Color) -> void:
	var fill := ColorRect.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = color
	fill.position = rect.position
	fill.size = rect.size
	parent.add_child(fill)
