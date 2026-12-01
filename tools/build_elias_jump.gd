extends SceneTree
## Cuts the new jump sheet (tools/sources/elias_jump_sheet.webp, 1600x533, eight
## figures) into Elias's three jump frames in assets/characters/elias/.
##
## The sheet runs: a run stride, a crouch, a take-off lean, three airborne
## poses, a landing crouch and a standing figure. The jump animation picks its
## frame from vertical speed (Player._update_animation: 0 rising, 1 apex,
## 2 falling), so the three airborne cells 3, 4 and 5 are the ones that ship.
##
## Scale: the rest of Elias's art is drawn as a ~185 px standing figure with a
## ~55 px head (idle/run). The old jump frames were drawn at roughly 78% of
## that, which is why he shrank mid-air. The sheet's own standing figure is
## 161 px tall, so the whole sheet is scaled by 185/161 (~1.14) - that puts its
## head at 55 px too and every pose on the same drawing scale as idle/run.
##
## The sheet is a lossy webp with a wide faint alpha halo: get_used_rect()
## reports a 345 px tall cell for a 149 px figure. Bounds are therefore taken
## at a 0.2 alpha threshold, and leftover sub-0.08 alpha is cleared so the halo
## does not ride along in the frames.
##
## Layout: frames sit on the same 123x189 canvas as the old jump frames, with
## the art's head line at y=2 (idle's head line) and its painted bounds centred
## horizontally. The sheet is drawn head-aligned, so keeping the head still and
## letting the legs tuck is what reads as a jump: Player moves the sprite with
## the jump physics, the pose only changes the limbs.
##
## Run from the repository root:
##   godot --headless --path . --script res://tools/build_elias_jump.gd

const SOURCE := "res://tools/sources/elias_jump_sheet.webp"
const OUT := "res://assets/characters/elias/jump_%d.png"

## Sheet cells in animation order: rising, apex, falling.
const CELLS := [3, 4, 5]
## The sheet's upright figure, which sets the drawing scale.
const STANDING_CELL := 7
## Standing height and head line of the rest of the art (idle_0 is 185 px tall).
const TARGET_HEIGHT := 185.0
const CANVAS := Vector2i(123, 189)
const HEAD_Y := 2
## Alpha thresholds: where a figure ends, and what counts as leftover halo.
const EDGE_ALPHA := 0.2
const HALO_ALPHA := 0.08


func _init() -> void:
	var sheet := Image.load_from_file(SOURCE)
	if sheet == null:
		push_error("Could not load %s" % SOURCE)
		quit(1)
		return
	var runs := _column_runs(sheet)
	print("sheet %s, %d figures" % [sheet.get_size(), runs.size()])
	if runs.size() <= STANDING_CELL:
		push_error("expected %d figures, found %d" % [STANDING_CELL + 1, runs.size()])
		quit(1)
		return

	var scale := TARGET_HEIGHT / float(_art(sheet, runs[STANDING_CELL]).get_height())
	print("standing figure scaled by %.4f" % scale)

	for index in CELLS.size():
		var art := _art(sheet, runs[CELLS[index]])
		var scaled := art.duplicate(true) as Image
		# CUBIC keeps the whole figure. LANCZOS and BILINEAR drop most of a
		# transparent-background image like this one at these sizes.
		scaled.resize(
			maxi(1, int(round(art.get_width() * scale))),
			maxi(1, int(round(art.get_height() * scale))),
			Image.INTERPOLATE_CUBIC)

		var frame := Image.create(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)
		frame.fill(Color(0, 0, 0, 0))
		var dest := Vector2i((CANVAS.x - scaled.get_width()) / 2, HEAD_Y)
		frame.blit_rect(scaled, Rect2i(Vector2i.ZERO, scaled.get_size()), dest)

		var path := OUT % index
		if frame.save_png(path) != OK:
			push_error("Could not write %s" % path)
			quit(1)
			return
		print("wrote %s from cell %d (%dx%d at %s)" % [
			path, CELLS[index], scaled.get_width(), scaled.get_height(), dest])
	quit(0)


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


## One figure's pixels, cropped to its thresholded bounds with the halo cleared.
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
	var art := Image.create(max_x - min_x + 1, max_y - min_y + 1, false,
		Image.FORMAT_RGBA8)
	art.blit_rect(strip, Rect2i(min_x, min_y, art.get_width(), art.get_height()),
		Vector2i.ZERO)
	for y in art.get_height():
		for x in art.get_width():
			var color := art.get_pixel(x, y)
			if color.a < HALO_ALPHA:
				art.set_pixel(x, y, Color(0, 0, 0, 0))
	return art
