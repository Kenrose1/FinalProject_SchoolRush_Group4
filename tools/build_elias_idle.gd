extends SceneTree
## Cuts the start-line idle sheet (tools/sources/elias_idle_sheet.webp, 1600x533,
## eight 200 px cells) into Elias's idle frames in assets/characters/elias/.
##
## The sheet runs one fidget and returns to standing: arms down, a drink can
## coming up, two sips with the head tipped back, the can coming down, and the
## standing pose again. Frame 0 and frame 7 are both upright, so the loop reads
## as a whole beat rather than a cut.
##
## Scale: the rest of Elias's art is a ~185 px standing figure (idle_0 spans
## y=2..186). The sheet's figures are 292 px tall, so the whole sheet is scaled
## by 185/292 (~0.63) - the same whole-figure normalisation the jump sheet gets,
## so the head keeps its proportion instead of being guessed at.
##
## Registration: the sheet's figures are AI-drawn in a grid that does not line
## them up exactly (the backpack swings), so centring each cell on its painted
## bounds would slide the whole body sideways every frame. The frames are lined
## up on the planted feet instead - the bottom rows of the figure, which do not
## move in an idle - so the body stays put and only the pack and arms swing.
##
## Layout: the same 123x189 canvas as the other states, with the painted ground
## line at y=186 (idle_0's) and the head line falling out at y=2.
##
## Run from the repository root:
##   godot --headless --path . --script res://tools/build_elias_idle.gd

const SOURCE := "res://tools/sources/elias_idle_sheet.webp"
const OUT := "res://assets/characters/elias/idle_%d.png"

## The sheet is eight equal cells; every one is a frame of the loop.
const CELLS := [0, 1, 2, 3, 4, 5, 6, 7]
const CELL_WIDTH := 200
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
	var sheet := Image.load_from_file(SOURCE)
	if sheet == null:
		push_error("Could not load %s" % SOURCE)
		quit(1)
		return
	if sheet.get_width() < CELL_WIDTH * CELLS.size():
		push_error("expected %d cells of %d px, sheet is %s" % [
			CELLS.size(), CELL_WIDTH, sheet.get_size()])
		quit(1)
		return

	# The scale comes from the first cell, which is the upright standing pose.
	var standing := _art(sheet, CELLS[0])
	if standing == null:
		quit(1)
		return
	var scale := TARGET_HEIGHT / float(standing.get_height())
	print("sheet %s, %d frames, standing figure %d px, scale %.4f" % [
		sheet.get_size(), CELLS.size(), standing.get_height(), scale])

	for index in CELLS.size():
		var art := standing if index == 0 else _art(sheet, CELLS[index])
		if art == null:
			quit(1)
			return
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

		var path := OUT % index
		if frame.save_png(path) != OK:
			push_error("Could not write %s" % path)
			quit(1)
			return
		print("wrote %s from cell %d (%dx%d at %s, feet at %.1f)" % [
			path, CELLS[index], scaled.get_width(), scaled.get_height(), dest, feet_x])

	quit(0)


## One frame's pixels: its cell, cropped to the thresholded painted bounds with
## the webp's faint halo cleared.
func _art(sheet: Image, cell: int) -> Image:
	var x0 := cell * CELL_WIDTH
	var min_x := x0 + CELL_WIDTH
	var max_x := x0 - 1
	var min_y := sheet.get_height()
	var max_y := -1
	for y in sheet.get_height():
		for x in range(x0, x0 + CELL_WIDTH):
			if sheet.get_pixel(x, y).a > EDGE_ALPHA:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < 0:
		push_error("cell %d is empty" % cell)
		return null
	var art := Image.create(max_x - min_x + 1, max_y - min_y + 1, false,
		Image.FORMAT_RGBA8)
	art.blit_rect(sheet,
		Rect2i(min_x, min_y, art.get_width(), art.get_height()), Vector2i.ZERO)
	for y in art.get_height():
		for x in art.get_width():
			if art.get_pixel(x, y).a < HALO_ALPHA:
				art.set_pixel(x, y, Color(0, 0, 0, 0))
	return art


## Horizontal centre of the shoes, in the frame's own pixels.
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
