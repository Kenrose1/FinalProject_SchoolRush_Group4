extends SceneTree
## Cuts the start-line idle sheets into Elias's idle frames in
## assets/characters/elias/, one frame set per variant:
##
##   idle_a  tools/sources/elias_idle_a.webp  a drink can
##   idle_b  tools/sources/elias_idle_b.webp  rummaging in the backpack
##   idle_c  tools/sources/elias_idle_c.webp  checking his phone
##
## A run picks one of them at random (Player picks in _ready), so the countdown
## never looks the same twice. Sheets that are not on disk are skipped, which
## keeps the tool useful while the set is still being drawn.
##
## Each sheet is a row of figures ending back on the standing pose, so the whole
## row loops as one beat. The figure count is read from the sheet: figures are
## separated by transparent columns, so a sheet can be 8 or 12 cells without the
## tool knowing in advance.
##
## Scale: the rest of Elias's art is a ~185 px standing figure (idle_0 spans
## y=2..186), so the sheet's own standing figure - its first cell - sets the
## scale. This is the same whole-figure normalisation the jump sheet gets, so
## the head keeps its proportion instead of being guessed at.
##
## Registration: the figures are AI-drawn and do not line up exactly (the
## backpack swings), so centring each one on its painted bounds would slide the
## whole body sideways every frame. The frames are lined up on the planted feet
## instead - the bottom rows of the figure, which do not move in an idle - so
## the body stays put and only the pack and arms swing.
##
## Run from the repository root:
##   godot --headless --path . --script res://tools/build_elias_idle.gd

const SOURCES := {
	"a": "res://tools/sources/elias_idle_a.webp",
	"b": "res://tools/sources/elias_idle_b.webp",
	"c": "res://tools/sources/elias_idle_c.webp",
}
const OUT := "res://assets/characters/elias/idle_%s_%d.png"

## Standing height and ground line of the rest of the art (idle_0 is 185 tall,
## its painted feet on y=186).
const TARGET_HEIGHT := 185.0
const CANVAS := Vector2i(123, 189)
const GROUND_Y := 186
## Rows above the painted bottom used to find the planted feet.
const FEET_ROWS := 25
## Alpha thresholds: where a figure ends, and what counts as leftover halo.
const EDGE_ALPHA := 0.2
const HALO_ALPHA := 0.08


func _init() -> void:
	var built := 0
	for variant: String in SOURCES:
		var path: String = SOURCES[variant]
		if not FileAccess.file_exists(path):
			print("skip %s (not on disk)" % path)
			continue
		built += _build(variant, path)
	if built == 0:
		push_error("no idle sheets found")
		quit(1)
		return
	print("wrote %d idle frames" % built)
	quit(0)


## Cuts one sheet and returns how many frames it produced (0 on failure).
func _build(variant: String, path: String) -> int:
	var sheet := Image.load_from_file(path)
	if sheet == null:
		push_error("Could not load %s" % path)
		quit(1)
		return 0
	var runs := _column_runs(sheet)
	print("%s: %s, %d figures" % [path, sheet.get_size(), runs.size()])
	if runs.is_empty():
		push_error("no figures in %s" % path)
		quit(1)
		return 0

	# The first figure is the upright standing pose, and it sets the scale.
	var standing := _art(sheet, runs[0])
	if standing == null:
		quit(1)
		return 0
	var scale := TARGET_HEIGHT / float(standing.get_height())

	var written := 0
	for index in runs.size():
		var art := standing if index == 0 else _art(sheet, runs[index])
		if art == null:
			quit(1)
			return written
		var feet_x := _feet_center(art)
		var scaled := art.duplicate(true) as Image
		# CUBIC keeps the whole figure; LANCZOS and BILINEAR drop most of a
		# transparent-background image like this one at these sizes.
		scaled.resize(
			maxi(1, int(round(art.get_width() * scale))),
			maxi(1, int(round(art.get_height() * scale))),
			Image.INTERPOLATE_CUBIC)

		var frame := Image.create(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)
		frame.fill(Color(0, 0, 0, 0))
		var dest := Vector2i(
			int(round(CANVAS.x * 0.5 - feet_x * scale)),
			GROUND_Y - scaled.get_height() + 1)
		frame.blit_rect(scaled, Rect2i(Vector2i.ZERO, scaled.get_size()), dest)

		var out := OUT % [variant, index]
		if frame.save_png(out) != OK:
			push_error("Could not write %s" % out)
			quit(1)
			return written
		written += 1
	print("  scale %.4f, %d frames (standing figure %d px)" % [
		scale, written, standing.get_height()])
	return written


## Horizontal runs of the sheet that contain any visible pixel: one per figure.
func _column_runs(img: Image) -> Array[Vector2i]:
	var runs: Array[Vector2i] = []
	var start := -1
	for x in img.get_width():
		var occupied := false
		for y in img.get_height():
			if img.get_pixel(x, y).a > EDGE_ALPHA:
				occupied = true
				break
		if occupied and start < 0:
			start = x
		elif not occupied and start >= 0:
			runs.append(Vector2i(start, x - 1))
			start = -1
	if start >= 0:
		runs.append(Vector2i(start, img.get_width() - 1))
	return runs


## One figure's pixels, cropped to its thresholded bounds with the webp's faint
## halo cleared.
func _art(img: Image, run: Vector2i) -> Image:
	var strip := img.get_region(
		Rect2i(run.x, 0, run.y - run.x + 1, img.get_height()))
	var min_x := strip.get_width()
	var max_x := -1
	var min_y := strip.get_height()
	var max_y := -1
	for y in strip.get_height():
		for x in strip.get_width():
			if strip.get_pixel(x, y).a > EDGE_ALPHA:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < 0:
		push_error("empty figure at %s" % run)
		return null
	var art := Image.create(max_x - min_x + 1, max_y - min_y + 1, false,
		Image.FORMAT_RGBA8)
	art.blit_rect(strip, Rect2i(min_x, min_y, art.get_width(), art.get_height()),
		Vector2i.ZERO)
	for y in art.get_height():
		for x in art.get_width():
			if art.get_pixel(x, y).a < HALO_ALPHA:
				art.set_pixel(x, y, Color(0, 0, 0, 0))
	return art


## Horizontal centre of the shoes, in the figure's own pixels.
func _feet_center(art: Image) -> float:
	var top := maxi(0, art.get_height() - FEET_ROWS)
	var min_x := art.get_width()
	var max_x := -1
	for y in range(top, art.get_height()):
		for x in art.get_width():
			if art.get_pixel(x, y).a > EDGE_ALPHA:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
	if max_x < 0:
		return art.get_width() * 0.5
	return (min_x + max_x + 1) * 0.5
