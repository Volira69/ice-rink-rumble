class_name UiIcon
extends Control
## Vector-drawn upgrade badge. No bitmap assets are needed.

# Style constants (single source of truth for icon framing).
const ICON_SIZE := 64.0
const LINE_WIDTH := 4.0
const BORDER_WIDTH := 2.0
const BORDER_WIDTH_HOVER := 3.0
const CORNER_RADIUS_FACTOR := 0.22

var kind := "damage"
var accent := Color("#ffcb5c")
## Unique id of the item / weapon. Different ids with the same base glyph get
## a different rotation, frame style and set of ornaments.
var icon_key := ""


func setup(p_kind: String, p_accent: Color, p_key: String = "") -> void:
	kind = p_kind
	accent = p_accent
	icon_key = p_key
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _key_hash(k: String) -> int:
	var h := 2166136261
	var src := k if k != "" else kind
	for i in src.length():
		h = ((h ^ src.unicode_at(i)) * 16777619) & 0x7fffffff
	return h


func _poly(center: Vector2, radius: float, sides: int, rot: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in sides:
		var a := rot + TAU * float(i) / float(sides)
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	draw_colored_polygon(pts, color)


func _ornament(pos: Vector2, s: float, orn: int, accent_c: Color, white: Color) -> void:
	match orn:
		0:
			draw_circle(pos, s * 0.55, white)
		1:
			_star(pos, s, s * 0.34, 4, accent_c, 0.0)
		2:
			_poly(pos, s, 4, PI * 0.25, white)
		3:
			draw_line(pos + Vector2(-s, 0.0), pos + Vector2(s, 0.0), accent_c, 2.2, true)
			draw_line(pos + Vector2(0.0, -s), pos + Vector2(0.0, s), accent_c, 2.2, true)
		4:
			for i in 3:
				var a := float(i) * PI / 3.0
				var d := Vector2(cos(a), sin(a)) * s
				draw_line(pos - d, pos + d, white, 1.8, true)
		5:
			_poly(pos, s, 3, -PI * 0.5, accent_c)


func _draw_back(center: Vector2, r0: float) -> void:
	draw_circle(center, r0, Color(accent.r, accent.g, accent.b, 0.16))
	draw_arc(center, r0 - 2.5, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.85), 2.5, true)
	var style := (_key_hash(icon_key) / 4) % 5
	match style:
		0:
			draw_arc(center, r0 * 0.78, 0.0, TAU, 28, Color(1, 1, 1, 0.10), 2.0, true)
		1:
			for i in 12:
				var a := TAU * float(i) / 12.0
				var dir := Vector2(cos(a), sin(a))
				draw_line(center + dir * r0 * 0.66, center + dir * r0 * 0.82, Color(accent.r, accent.g, accent.b, 0.45), 2.0, true)
		2:
			draw_arc(center, r0 * 0.72, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.35), 1.5, true)
			draw_arc(center, r0 * 0.84, 0.0, TAU, 28, Color(1, 1, 1, 0.12), 1.5, true)
		3:
			_poly(center, r0 * 0.74, 6, 0.0, Color(accent.r, accent.g, accent.b, 0.10))
		4:
			_poly(center, r0 * 0.78, 4, 0.0, Color(1, 1, 1, 0.06))


func _draw_front(center: Vector2, r0: float, white: Color) -> void:
	var h := _key_hash(icon_key)
	var accent_c := Color(accent.r, accent.g, accent.b, 0.9)
	var orn := (h / 28) % 6
	var ang := float((h / 168) % 360) * PI / 180.0
	var dir := Vector2(cos(ang), sin(ang))
	_ornament(center + dir * r0 * 0.66, r0 * 0.13, orn, accent_c, white)
	_ornament(center - dir * r0 * 0.66, r0 * 0.13, orn, accent_c, white)
	var orn2 := (h / 1008) % 6
	var dir2 := Vector2(-dir.y, dir.x)
	_ornament(center + dir2 * r0 * 0.68, r0 * 0.085, orn2, accent_c, white)
	_ornament(center - dir2 * r0 * 0.68, r0 * 0.085, orn2, accent_c, white)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	var r0: float = minf(size.x, size.y) * 0.5
	var white := Color("#f7fcff")
	var h := _key_hash(icon_key)
	_draw_back(center, r0)
	var rot := (float(h % 7) - 3.0) * deg_to_rad(5.0)
	var scale_g := 0.78 + 0.06 * float((h / 7) % 3)
	var shift := Vector2(float((h / 21) % 7) - 3.0, float((h / 147) % 7) - 3.0) * r0 * 0.012
	draw_set_transform(center + shift, rot, Vector2.ONE)
	var c := Vector2.ZERO
	var r: float = r0 * scale_g
	draw_circle(c, r * 1.06, Color(accent.r, accent.g, accent.b, 0.12))
	match kind:
		"damage":
			_star(c, r * 0.62, r * 0.30, 8, accent, -PI * 0.5)
			_star(c, r * 0.34, r * 0.16, 8, white, -PI * 0.5)
		"attack_speed":
			var bolt := PackedVector2Array([
				c + Vector2(r * 0.10, -r * 0.64), c + Vector2(-r * 0.42, r * 0.10),
				c + Vector2(-r * 0.05, r * 0.10), c + Vector2(-r * 0.16, r * 0.64),
				c + Vector2(r * 0.44, -r * 0.12), c + Vector2(r * 0.07, -r * 0.12),
			])
			draw_colored_polygon(bolt, accent)
			draw_polyline(PackedVector2Array([bolt[0], bolt[1], bolt[2], bolt[3], bolt[4], bolt[5], bolt[0]]), white, 2.2, true)
		"max_hp":
			var top := c.y - r * 0.12
			draw_circle(Vector2(c.x - r * 0.23, top), r * 0.27, accent)
			draw_circle(Vector2(c.x + r * 0.23, top), r * 0.27, accent)
			var heart := PackedVector2Array([
				Vector2(c.x - r * 0.49, top + r * 0.11), Vector2(c.x + r * 0.49, top + r * 0.11),
				Vector2(c.x, c.y + r * 0.55),
			])
			draw_colored_polygon(heart, accent)
			# little shine on the left lobe
			draw_circle(Vector2(c.x - r * 0.29, top - r * 0.07), r * 0.07, Color(1, 1, 1, 0.65))
		"move_speed":
			for offset in [-0.26, 0.18]:
				var pts := PackedVector2Array([
					c + Vector2(r * offset - r * 0.08, -r * 0.38),
					c + Vector2(r * offset + r * 0.22, 0.0),
					c + Vector2(r * offset - r * 0.08, r * 0.38),
				])
				draw_polyline(pts, accent, r * 0.15, true)
				draw_circle(pts[1], r * 0.07, white)
			# speed lines
			draw_line(c + Vector2(-r * 0.58, -r * 0.2), c + Vector2(-r * 0.38, -r * 0.2), Color(white.r, white.g, white.b, 0.65), 2.5, true)
			draw_line(c + Vector2(-r * 0.58, r * 0.2), c + Vector2(-r * 0.38, r * 0.2), Color(white.r, white.g, white.b, 0.65), 2.5, true)
		"projectiles":
			for i in 3:
				var x := c.x - r * 0.42 + r * 0.30 * i
				_fish(Vector2(x, c.y + (i - 1) * r * 0.31), r * 0.25, accent if i == 1 else Color(accent.r, accent.g, accent.b, 0.8), white)
		"pierce":
			# arrow going right through two plates
			draw_line(c + Vector2(-r * 0.62, 0), c + Vector2(r * 0.5, 0), accent, r * 0.13, true)
			var head := PackedVector2Array([
				c + Vector2(r * 0.68, 0), c + Vector2(r * 0.32, -r * 0.26), c + Vector2(r * 0.32, r * 0.26),
			])
			draw_colored_polygon(head, accent)
			for bx in [-0.16, 0.10]:
				var bx_pos: float = c.x + r * bx
				draw_line(Vector2(bx_pos, c.y - r * 0.46), Vector2(bx_pos, c.y - r * 0.14), white, 3.0, true)
				draw_line(Vector2(bx_pos, c.y + r * 0.14), Vector2(bx_pos, c.y + r * 0.46), white, 3.0, true)
		"pickup":
			# Bold horseshoe magnet: thick U body, bright pole caps, shine and sparks.
			var mc := c + Vector2(0, -r * 0.14)
			var mr := r * 0.45
			var mw := r * 0.29
			var leg_len := r * 0.56
			var dark := accent.darkened(0.45)
			var left := mc + Vector2(-mr, 0.0)
			var right := mc + Vector2(mr, 0.0)
			# dark under-shape for contrast on the navy badge
			draw_arc(mc, mr, PI, TAU, 32, dark, mw + r * 0.08, true)
			draw_line(left, left + Vector2(0.0, leg_len), dark, mw + r * 0.08, true)
			draw_line(right, right + Vector2(0.0, leg_len), dark, mw + r * 0.08, true)
			draw_circle(left, mw * 0.5 + r * 0.04, dark)
			draw_circle(right, mw * 0.5 + r * 0.04, dark)
			# main body
			draw_arc(mc, mr, PI, TAU, 32, accent, mw, true)
			draw_line(left, left + Vector2(0.0, leg_len), accent, mw, true)
			draw_line(right, right + Vector2(0.0, leg_len), accent, mw, true)
			draw_circle(left, mw * 0.5, accent)
			draw_circle(right, mw * 0.5, accent)
			# bright pole caps at the leg ends
			for bx in [-mr, mr]:
				var tip_top: Vector2 = mc + Vector2(bx, leg_len - r * 0.20)
				var tip_bot: Vector2 = mc + Vector2(bx, leg_len)
				draw_line(tip_top, tip_bot, white, mw * 1.02, true)
				draw_line(tip_top + Vector2(-mw * 0.5, 0.0), tip_top + Vector2(mw * 0.5, 0.0), dark, r * 0.05, true)
				draw_circle(tip_bot - Vector2(0.0, mw * 0.36), mw * 0.36, white)
			# glossy highlight on the arch
			draw_arc(mc, mr - mw * 0.26, PI * 1.08, PI * 1.44, 12, Color(1, 1, 1, 0.6), r * 0.075, true)
			# little sparks of attraction near the poles
			_star(c + Vector2(r * 0.58, -r * 0.52), r * 0.16, r * 0.06, 4, white, 0.0)
			_star(c + Vector2(-r * 0.60, r * 0.20), r * 0.11, r * 0.04, 4, white, 0.0)
			_star(c + Vector2(r * 0.62, r * 0.14), r * 0.09, r * 0.035, 4, Color(accent.r, accent.g, accent.b, 0.95), 0.0)
		"fish":
			# big fish facing right with a tail and an eye
			_fish(c + Vector2(-r * 0.05, 0.0), r * 0.42, accent, white)
			var fin := PackedVector2Array([
				c + Vector2(-r * 0.05, -r * 0.40), c + Vector2(r * 0.16, -r * 0.68), c + Vector2(r * 0.24, -r * 0.36),
			])
			draw_colored_polygon(fin, Color(accent.r, accent.g, accent.b, 0.8))
		"luck":
			# four-leaf clover
			for i in 4:
				var a := PI * 0.25 + float(i) * PI * 0.5
				var leaf_c := c + Vector2(cos(a), sin(a)) * r * 0.28
				draw_circle(leaf_c, r * 0.26, accent)
				draw_arc(leaf_c, r * 0.26, 0.0, TAU, 16, white, 1.6, true)
			draw_line(c + Vector2(0.0, r * 0.15), c + Vector2(r * 0.22, r * 0.66), accent, r * 0.12, true)
			draw_circle(c, r * 0.11, white)
		"beak_sword":
			# diagonal beak blade
			var tip := c + Vector2(r * 0.62, -r * 0.58)
			var base := c + Vector2(-r * 0.44, r * 0.52)
			draw_line(base, tip, accent, r * 0.20, true)
			var head := PackedVector2Array([
				c + Vector2(r * 0.70, -r * 0.68), c + Vector2(r * 0.26, -r * 0.56), c + Vector2(r * 0.56, -r * 0.22),
			])
			draw_colored_polygon(head, white)
			for k in 2:
				var p0 := c + Vector2(-r * 0.34 + k * r * 0.22, r * 0.50 + k * r * 0.22)
				draw_line(p0, p0 + Vector2(r * 0.26, -r * 0.26), Color(white.r, white.g, white.b, 0.85), 3.0, true)
		"ice_net":
			# snowflake net
			for i in 3:
				var a := float(i) * PI / 3.0
				var d := Vector2(cos(a), sin(a)) * r * 0.58
				draw_line(c - d, c + d, accent, r * 0.11, true)
				for sgn in [-1.0, 1.0]:
					var arm: Vector2 = c + d * sgn
					var back: Vector2 = (d * sgn).normalized() * -r * 0.22
					for ang in [PI * 0.75, -PI * 0.75]:
						draw_line(arm, arm + back.rotated(ang), accent, r * 0.08, true)
			draw_circle(c, r * 0.14, white)
		"bomb":
			# egg bomb with a fuse
			draw_circle(c + Vector2(0.0, r * 0.14), r * 0.46, accent)
			draw_circle(c + Vector2(-r * 0.16, r * 0.02), r * 0.12, Color(1, 1, 1, 0.65))
			draw_circle(c + Vector2(r * 0.18, r * 0.24), r * 0.07, Color("#3d5a80"))
			draw_circle(c + Vector2(-r * 0.20, r * 0.34), r * 0.06, Color("#3d5a80"))
			draw_line(c + Vector2(r * 0.2, -r * 0.26), c + Vector2(r * 0.44, -r * 0.56), white, r * 0.10, true)
			_star(c + Vector2(r * 0.50, -r * 0.60), r * 0.20, r * 0.08, 4, white, 0.0)
		_:
			_star(c, r * 0.5, r * 0.24, 5, accent, -PI * 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_front(center, r0, white)


func _star(center: Vector2, outer: float, inner: float, points: int, color: Color, rotation: float) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := rotation + float(i) * PI / float(points)
		var radius := outer if i % 2 == 0 else inner
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	draw_colored_polygon(pts, color)


func _fish(center: Vector2, s: float, body_color: Color, eye_color: Color) -> void:
	# body pointing right, small tail on the left
	draw_circle(center, s, body_color)
	var tail := PackedVector2Array([
		center + Vector2(-s * 0.72, 0.0), center + Vector2(-s * 1.55, -s * 0.72),
		center + Vector2(-s * 1.55, s * 0.72),
	])
	draw_colored_polygon(tail, body_color)
	draw_circle(center + Vector2(s * 0.34, -s * 0.22), s * 0.17, eye_color)
