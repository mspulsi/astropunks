extends SceneTree
## Renders the app icon (res://art/icon.png, 1024x1024, opaque as the App Store
## requires): the orange hero's head from the key art, cut out along the
## helmet (no shoulders or scarf) and centered (the user's choice,
## 2026-12-02: one character's head rather than the whole group), blown up
## with crisp pixels over the menus' space sky, with a soft blue glow behind it. (Corner brackets were tried and dropped: they clashed
## with the helmet's horns.) Run again whenever the
## branding changes:
##   godot --path game -s res://tools/render_icon.gd
## (needs a window, not --headless, to render).

const SIZE := 1024
const OUT := "res://art/icon.png"
# The orange hero's head in key_art.png: everything above the scarf, plus the
# helmet's pointed chin between the scarf's two sides.
const HEAD_OUTLINE := [Vector2(530, 170), Vector2(730, 170), Vector2(730, 330), Vector2(683, 330),
	Vector2(645, 366), Vector2(603, 366), Vector2(570, 330), Vector2(530, 330)]
const HEAD_HEIGHT := 0.7  # of the icon


class Glow extends Control:
	func _draw() -> void:
		var c := size / 2.0
		for i in 24:
			var r := size.x * (0.46 - i * 0.016)
			draw_circle(c, r, Color(UI.ACCENT, 0.018))


func _initialize() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var view := Vector2(SIZE, SIZE)
	var sky := SpaceBackdrop.new()
	sky.size = view
	sky.set_process(false)
	vp.add_child(sky)
	var glow := Glow.new()
	glow.size = view
	vp.add_child(glow)
	var art := TextureRect.new()
	art.texture = ImageTexture.create_from_image(_cut_head())
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # keep the pixel art crisp
	var head_size := Vector2(art.texture.get_size())
	art.size = head_size * (SIZE * HEAD_HEIGHT / head_size.y)
	art.position = (view - art.size) / 2.0
	vp.add_child(art)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)  # no alpha: iOS icons must be opaque
	image.save_png(ProjectSettings.globalize_path(OUT))
	print("Wrote ", OUT, " ", image.get_size())
	quit()


## The head alone: the key art outside HEAD_OUTLINE made transparent, then
## trimmed to what is left.
func _cut_head() -> Image:
	var art: Image = load("res://art/key_art.png").get_image()
	art.convert(Image.FORMAT_RGBA8)
	var outline := PackedVector2Array(HEAD_OUTLINE)
	var box := Rect2i(530, 170, 200, 197)
	var head := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
	for y in box.size.y:
		for x in box.size.x:
			var at := box.position + Vector2i(x, y)
			if Geometry2D.is_point_in_polygon(Vector2(at) + Vector2(0.5, 0.5), outline):
				head.set_pixel(x, y, art.get_pixelv(at))
	return head.get_region(head.get_used_rect())
