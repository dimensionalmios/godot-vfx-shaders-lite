extends Node2D
# VFX Shaders Lite demo: three scenes on the meadow of Almios, one per shader.
#   1 magic circle (Space summons it again, C changes its colour)
#   2 waterfall (Up / Down change the amount of white streaks)
#   3 lightning (a click strikes where the mouse is)
# The demo tours the three scenes on its own until a key or a click.

const DIR := "res://addons/almios_vfx_shaders_lite/"
const H := 720.0
const NAMES := ["Magic circle", "Waterfall", "Lightning"]
const HELP := [
	"Space summon again   C colour",
	"Up/Down streaks %d%%",
	"Click to strike",
]
const FULL := [
	"15 presets, a seal generator and 3D in Magic Circle FX",
	"lakes, sea, rain, lava and ice in Water and Liquids FX",
	"bolts between nodes, chains and storms in Lightning FX",
]
const COLORS := [Color(0.55, 0.8, 1.0), Color(1.0, 0.72, 0.35), Color(0.75, 0.55, 1.0), Color(0.5, 1.0, 0.6)]

var _scene := 0
var _tour := true
var _tour_t := 0.0
var _t := 0.0
var _stage: Node2D
var _extra := 0.0   # units of sky above the 720 of the scene, in a tall window
var _help: Label
var _bg: Sprite2D
var _knight: Sprite2D
var _knight_rest := Vector2.ONE
var _mat: ShaderMaterial
var _rect: ColorRect
# magic circle
var _appear := 0.0
var _color_i := 0
# waterfall
var _streaks := 0.8
var _ripples: _Ripples
# lightning
var _strike := 0.0
var _strike_n := 0
var _idle := 0.0
var _hit_x := 0.0
var _pool: Sprite2D


func _ready() -> void:
	_build_ui()
	get_viewport().size_changed.connect(_build)
	_build()


func _w() -> float:
	return get_viewport_rect().size.x


func _build() -> void:
	if _stage != null:
		_stage.queue_free()
	_stage = Node2D.new()
	add_child(_stage)
	move_child(_stage, 0)
	var w := _w()
	# the scene is 720 units high and stands on the bottom of the window; in a taller window
	# (a phone held upright) the sky fills what is above it
	_extra = maxf(get_viewport_rect().size.y - H, 0.0)
	_stage.position.y = _extra
	_bg = Sprite2D.new()
	_bg.texture = load("res://demo/assets/backdrop.png")
	var k := maxf(w / _bg.texture.get_width(), (H + _extra) / _bg.texture.get_height())
	_bg.scale = Vector2(k, k)
	_bg.position = Vector2(w * 0.5, H - _bg.texture.get_height() * k * 0.5)
	_stage.add_child(_bg)
	_ripples = null
	_pool = null
	match _scene:
		0: _build_circle(w)
		1: _build_fall(w)
		2: _build_bolt(w)


func _shader_rect(file: String, pos: Vector2, size: Vector2) -> ColorRect:
	_rect = ColorRect.new()
	_rect.position = pos
	_rect.size = size
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load(DIR + file)
	_rect.material = _mat
	_stage.add_child(_rect)
	return _rect


func _add_knight(feet: Vector2, height: float) -> void:
	# a soft contact shadow: three nested ellipses, darker toward the feet
	for j in 3:
		var shadow := Polygon2D.new()
		var pts := PackedVector2Array()
		var f := 1.0 - j * 0.25
		for i in 32:
			var a := TAU * i / 32.0
			pts.append(feet + Vector2(cos(a) * height * 0.2 * f, sin(a) * height * 0.035 * f))
		shadow.polygon = pts
		shadow.color = Color(0.03, 0.05, 0.1, 0.13)
		_stage.add_child(shadow)
	_knight = Sprite2D.new()
	_knight.texture = load("res://demo/assets/knight.png")
	var k := height / _knight.texture.get_height()
	_knight.scale = Vector2(k, k)
	_knight_rest = _knight.scale
	# the picture keeps the feet 56 px above its bottom edge
	_knight.offset = Vector2(0, -(_knight.texture.get_height() * 0.5 - 56.0))
	_knight.position = feet
	_stage.add_child(_knight)


func _poly(points: Array, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array(points)
	p.color = color
	_stage.add_child(p)
	return p


func _build_circle(w: float) -> void:
	var feet := Vector2(w * 0.5, H * 0.82)
	var d := minf(w * 0.5, 620.0)
	_shader_rect("magic_circle_lite.gdshader", feet - Vector2(d, d) * 0.5, Vector2(d, d))
	_rect.pivot_offset = _rect.size * 0.5
	_rect.scale = Vector2(1.0, 0.3)   # squashed: the circle lies on the ground
	_mat.set_shader_parameter("line_width", 0.012)
	_mat.set_shader_parameter("color", COLORS[_color_i])
	_add_knight(feet, 300.0)


func _build_fall(w: float) -> void:
	# a rock face in three values, lit from the left, with a ledge the water pours from
	var rock := Color(0.36, 0.34, 0.40)
	var rock_dark := Color(0.24, 0.23, 0.30)
	var rock_light := Color(0.52, 0.49, 0.52)
	var x0 := w * 0.36
	var x1 := w + 20.0
	var top := H * 0.16
	var base := H * 0.86
	var fx := w * 0.56              # the middle of the fall
	var fw := 250.0
	_poly([Vector2(x0, base), Vector2(x0 + 26, H * 0.55), Vector2(x0 - 18, H * 0.40), Vector2(x0 + 38, top),
		Vector2(x1, top - 22), Vector2(x1, base)], rock)
	# the wet hollow behind the fall, with uneven sides
	_poly([Vector2(fx - fw * 0.72, top + 14), Vector2(fx + fw * 0.7, top + 10), Vector2(fx + fw * 0.78, H * 0.45),
		Vector2(fx + fw * 0.7, H * 0.62), Vector2(fx + fw * 0.82, base), Vector2(fx - fw * 0.8, base),
		Vector2(fx - fw * 0.68, H * 0.6), Vector2(fx - fw * 0.78, H * 0.38)], rock_dark)
	_poly([Vector2(x0, base), Vector2(x0 + 26, H * 0.55), Vector2(x0 - 18, H * 0.40), Vector2(x0 + 38, top),
		Vector2(x0 + 76, top + 8), Vector2(x0 + 38, H * 0.42), Vector2(x0 + 76, H * 0.56), Vector2(x0 + 58, base)], rock_light)
	# strata on the right of the fall, shorter and longer in turn
	for i in 5:
		var y := top + H * (0.12 + 0.13 * i)
		var xa := fx + fw * (1.0 + 0.12 * (i % 2))
		_poly([Vector2(xa, y), Vector2(x1, y - 9), Vector2(x1, y + 9), Vector2(xa + 26, y + 12)], rock_dark)
	# the rock is built of uneven blocks: lighter and darker patches with a dark joint under
	# each, and moss where the spray keeps it wet
	for i in 26:
		var fi := float(i)
		var bx := x0 + 80.0 + (x1 - x0 - 120.0) * absf(sin(fi * 12.9898))
		var by := top + 30.0 + (base - top - 90.0) * absf(sin(fi * 78.233))
		if absf(bx - fx) < fw * 0.85:
			continue   # the hollow behind the fall stays dark
		var bw := 46.0 + 70.0 * absf(sin(fi * 3.7))
		var bh := 16.0 + 22.0 * absf(sin(fi * 5.1))
		var tone := rock.lightened(0.09) if i % 3 == 0 else rock.darkened(0.1)
		_poly([Vector2(bx, by), Vector2(bx + bw, by - 3), Vector2(bx + bw + 6, by + bh), Vector2(bx + 5, by + bh + 4)], tone)
		_poly([Vector2(bx + 5, by + bh + 4), Vector2(bx + bw + 6, by + bh), Vector2(bx + bw + 6, by + bh + 4), Vector2(bx + 5, by + bh + 8)], rock_dark)
	for side in [-1.0, 1.0]:
		for i in 5:
			var mx: float = fx + float(side) * fw * (0.6 + 0.06 * float(i % 2))
			var my := top + 60.0 + float(i) * 78.0
			var moss := PackedVector2Array()
			for j in 9:
				var an := TAU * float(j) / 9.0
				moss.append(Vector2(mx + cos(an) * (16.0 + 5.0 * sin(float(j) * 2.3 + float(i))), my + sin(an) * (9.0 + 3.0 * cos(float(j) * 1.7))))
			_poly(Array(moss), Color(0.26, 0.42, 0.3))
	# grass on top of the cliff
	_poly([Vector2(x0 + 32, top + 9), Vector2(x0 + 38, top - 9), Vector2(x1, top - 32), Vector2(x1, top - 7)], Color(0.36, 0.62, 0.30))
	# the pool: a dark wet bank first, the water inside it
	var ptop := H * 0.80
	var bank := PackedVector2Array()
	var edge := PackedVector2Array()
	var c := Vector2(fx - fw * 0.1, ptop + 7)
	for i in 13:
		var a := lerpf(PI * 1.02, PI * 0.5, i / 12.0)
		bank.append(c + Vector2(cos(a) * 330.0, sin(a) * 190.0))
		edge.append(c + Vector2(cos(a) * 310.0, sin(a) * 178.0))
	for arr: PackedVector2Array in [bank, edge]:
		arr.append(Vector2(x1, H + 80.0))
		arr.append(Vector2(x1, ptop))
	_poly(Array(bank), Color(0.20, 0.30, 0.22))
	_poly(Array(edge), Color(0.20, 0.45, 0.72))
	_ripples = _Ripples.new()
	_ripples.position = Vector2(fx, ptop + 34)
	_ripples.reach = fw
	_stage.add_child(_ripples)
	# the fall starts just under the turf, so the water pours from the rock, not from the grass
	_shader_rect("waterfall_lite.gdshader", Vector2(fx - fw * 0.5, top + 7), Vector2(fw, ptop + 30 - (top + 7)))
	_mat.set_shader_parameter("sheets", 7.0)
	_mat.set_shader_parameter("streaks", _streaks)
	var mist := _Mist.new()
	mist.position = Vector2(fx, ptop + 22)
	mist.reach = fw * 0.5
	_stage.add_child(mist)
	_add_knight(Vector2(maxf(w * 0.18, 150.0), H * 0.9), 280.0)


func _build_bolt(w: float) -> void:
	_add_knight(Vector2(w * 0.3, H * 0.88), 300.0)
	if _hit_x <= 0.0 or _hit_x > w:
		_hit_x = w * 0.62
	var ground := H * 0.86
	# from the top of the window, whatever its height, down to the ground
	_shader_rect("lightning_lite.gdshader", Vector2(_hit_x - 320.0, -20.0 - _extra), Vector2(640.0, ground + 20.0 + _extra))
	_mat.set_shader_parameter("strength", 0.0)
	# a pool of light on the ground where it lands
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_pool = Sprite2D.new()
	_pool.texture = tex
	_pool.scale = Vector2(4.2, 0.7)
	_pool.position = Vector2(_hit_x, ground)
	var pm := CanvasItemMaterial.new()
	pm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_pool.material = pm
	_pool.modulate = Color(0.55, 0.7, 1.0, 0.0)
	_stage.add_child(_pool)
	_mat.set_shader_parameter("seed", float(_strike_n) * 5.0)


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var pill := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04, 0.05, 0.1, 0.6)
	box.set_corner_radius_all(10)
	pill.add_theme_stylebox_override("panel", box)
	pill.position = Vector2(12, 10)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pill)
	_help = Label.new()
	_help.position = Vector2(24, 16)
	_help.add_theme_font_size_override("font_size", 19)
	_help.resized.connect(func() -> void: pill.size = _help.size + Vector2(24, 12))
	ui.add_child(_help)


func _show(i: int) -> void:
	_scene = i
	_appear = 0.0
	_strike = 0.0
	_idle = 1.2
	_build()


func _process(d: float) -> void:
	_t += d
	if _tour:
		_tour_t += d
		if _tour_t > 7.0:
			_tour_t = 0.0
			_show((_scene + 1) % 3)
	# the knight breathes
	var b := sin(_t * 2.1) * 0.012
	_knight.scale = _knight_rest * Vector2(1.0 - b * 0.5, 1.0 + b)
	var help: String = HELP[_scene]
	match _scene:
		0:
			_appear = minf(_appear + d / 1.1, 1.0)
			_mat.set_shader_parameter("appear", _appear)
			# dusk, so the circle reads; it lights the knight from below as it comes
			_bg.modulate = Color(0.34, 0.36, 0.52)
			var lit: Color = Color(0.72, 0.72, 0.72) + COLORS[_color_i] * 0.4
			_knight.modulate = Color(0.5, 0.52, 0.66).lerp(lit, _appear * 0.7)
		1:
			help = help % roundi(_streaks * 100.0)
			_bg.modulate = Color.WHITE
			_knight.modulate = Color.WHITE
		2:
			_idle -= d
			if _idle <= 0.0:
				_strike_at(_hit_x)
			_strike = maxf(_strike - d / 0.8, 0.0)
			var on := _strike * _strike
			_mat.set_shader_parameter("strength", on)
			# the flash lights the night meadow and the knight
			_bg.modulate = Color(0.2, 0.22, 0.36).lerp(Color(0.62, 0.68, 0.9), on * 0.8)
			_knight.modulate = Color(0.3, 0.32, 0.46).lerp(Color(0.95, 1.0, 1.15), on * 0.9)
			_pool.modulate = Color(0.55, 0.7, 1.0, 0.7 * on)
	_help.text = "1 2 3 scene: %s     %s     %s" % [NAMES[_scene], help, FULL[_scene]]


func _strike_at(x: float) -> void:
	_hit_x = x
	_strike = 1.0
	_strike_n += 1
	_idle = 1.6
	_rect.position.x = x - _rect.size.x * 0.5
	_pool.position.x = x
	_mat.set_shader_parameter("seed", float(_strike_n) * 5.0)


func _unhandled_input(e: InputEvent) -> void:
	var m := e as InputEventMouseButton
	if m != null and m.pressed and m.button_index == MOUSE_BUTTON_LEFT:
		_tour = false
		if _scene == 2:
			# the click is in window pixels; the scene is drawn 720 units high at any window size
			_strike_at(get_global_mouse_position().x)
		return
	var k := e as InputEventKey
	if k == null or not k.pressed:
		return
	if k.echo and k.keycode not in [KEY_UP, KEY_DOWN]:
		return
	# digits by their place on the keyboard: an AZERTY layout types & and " on the keys 1 and 2
	var digit := k.physical_keycode if k.physical_keycode >= KEY_0 and k.physical_keycode <= KEY_9 else k.keycode
	var pick := [KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3].find(digit)
	if pick >= 0:
		_tour = false
		_show(pick % 3)
		return
	match k.keycode:
		KEY_SPACE:
			_tour = false
			if _scene == 0:
				_appear = 0.0
		KEY_C:
			_tour = false
			if _scene == 0:
				_color_i = (_color_i + 1) % COLORS.size()
				_mat.set_shader_parameter("color", COLORS[_color_i])
		KEY_UP, KEY_DOWN:
			_tour = false
			if _scene == 1:
				_streaks = clampf(snappedf(_streaks + (0.1 if k.keycode == KEY_UP else -0.1), 0.1), 0.0, 1.0)
				_mat.set_shader_parameter("streaks", _streaks)


class _Ripples extends Node2D:
	# foam rings that leave the foot of the fall, widen and fade
	var reach := 250.0
	var _t := 0.0
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		for i in 4:
			var life := fmod(_t * 0.28 + i / 4.0, 1.0)
			var rx := reach * (0.45 + 0.75 * life)
			var pts := PackedVector2Array()
			for k in 49:
				var a := TAU * k / 48.0
				pts.append(Vector2(cos(a) * rx, sin(a) * rx * 0.14))
			draw_polyline(pts, Color(0.95, 0.98, 1.0, 0.55 * (1.0 - life)), 3.0 - 1.5 * life, true)


class _Mist extends Node2D:
	# round puffs of spray that rise from the landing, drift and shrink away
	var reach := 125.0
	var _t := 0.0
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		for i in 44:
			var seed_f := float(i) * 12.9898
			var life := fmod(_t * (0.35 + 0.2 * fmod(seed_f, 1.0)) + fmod(seed_f * 0.37, 1.0), 1.0)
			# spread evenly across the foot of the fall (a golden ratio step), not in clumps
			var x := (fmod(float(i) * 0.618034, 1.0) * 2.0 - 1.0) * reach * (0.8 + 0.25 * life)
			var y := -52.0 * life * (0.5 + fmod(seed_f * 0.19, 1.0)) + 8.0
			var r := (5.0 + 8.0 * fmod(seed_f * 0.53, 1.0)) * (1.0 - life * 0.6)
			draw_circle(Vector2(x, y), r, Color(0.95, 0.98, 1.0, 0.45 * (1.0 - life)))
