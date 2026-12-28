class_name ItemIcon
extends Control
## Square item badge: vector glyph (UiIcon) inside a rarity-coloured frame,
## with an "xN" stack counter. Used in the HUD tray, the weapon badge and in
## the shop. Hovering emits hover_started/hover_ended so the HUD can show a
## floating tooltip with the item name and effect.

# Style constants (single source of truth for icon framing).
const ICON_SIZE := 64.0
const LINE_WIDTH := 4.0
const BORDER_WIDTH := 2.0
const BORDER_WIDTH_HOVER := 3.0
const CORNER_RADIUS_FACTOR := 0.22

signal hover_started(icon)
signal hover_ended(icon)

var icon_kind := "damage"
var icon_key := ""
var accent := Color("#ffd166")
var rarity_color := Color("#dbe9f7")
var count := 1
var title := ""
var desc := ""
var rarity_title := ""
var _hover := false
var _glyph: UiIcon
var _font: Font
var _custom_tex: Texture2D


func setup(p_icon_kind: String, p_accent: Color, p_rarity_color: Color, p_size: float = 56.0, p_key: String = "") -> void:
	icon_kind = p_icon_kind
	icon_key = p_key
	accent = p_accent
	rarity_color = p_rarity_color
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)
	_update_custom_icon()
	if _glyph != null:
		_glyph.setup(icon_kind, accent, icon_key)
		_update_glyph_layout()
	queue_redraw()


## Hand-drawn icon of a passive item: res://assets/ui/item_<item_id>.png.
func _update_custom_icon() -> void:
	_custom_tex = null
	if icon_key != "":
		var path := "res://assets/ui/item_%s.png" % icon_key
		if ResourceLoader.exists(path):
			_custom_tex = load(path)
	if _glyph != null:
		_glyph.visible = _custom_tex == null


func _ready() -> void:
	_font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_build_glyph()
	_update_glyph_layout()


func _build_glyph() -> void:
	if _glyph != null:
		return
	_glyph = UiIcon.new()
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.setup(icon_kind, accent, icon_key)
	_glyph.visible = _custom_tex == null
	add_child(_glyph)


func _update_glyph_layout() -> void:
	if _glyph == null:
		return
	var m := maxf(6.0, size.x * 0.13)
	_glyph.position = Vector2(m, m)
	_glyph.size = Vector2(size.x - m * 2.0, size.y - m * 2.0)
	_glyph.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_glyph_layout()


## Replaces all data at once (keeps the node, no children are rebuilt).
func set_data(p_icon_kind: String, p_accent: Color, p_rarity_color: Color, p_count: int = 1, p_key: String = "") -> void:
	icon_kind = p_icon_kind
	if p_key != "":
		icon_key = p_key
	accent = p_accent
	rarity_color = p_rarity_color
	count = maxi(1, p_count)
	_update_custom_icon()
	_build_glyph()
	if _glyph != null:
		_glyph.setup(icon_kind, accent, icon_key)
		_glyph.visible = _custom_tex == null
	queue_redraw()


func increment() -> void:
	count += 1
	queue_redraw()


func set_meta_text(p_title: String, p_desc: String, p_rarity_title: String) -> void:
	title = p_title
	desc = p_desc
	rarity_title = p_rarity_title


func _on_mouse_entered() -> void:
	_hover = true
	queue_redraw()
	hover_started.emit(self)


func _on_mouse_exited() -> void:
	_hover = false
	queue_redraw()
	hover_ended.emit(self)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.11, 0.22, 0.96)
	sb.border_color = rarity_color if not _hover else rarity_color.lightened(0.35)
	sb.set_border_width_all(BORDER_WIDTH_HOVER if _hover else BORDER_WIDTH)
	sb.set_corner_radius_all(int(maxf(6.0, size.x * CORNER_RADIUS_FACTOR)))
	draw_style_box(sb, rect)
	if _custom_tex != null:
		var pad := maxf(4.0, size.x * 0.10)
		draw_texture_rect(_custom_tex, Rect2(Vector2(pad, pad), size - Vector2(pad, pad) * 2.0), false)
	if count > 1 and _font != null:
		var text := "x%d" % count
		var fs := int(maxf(12.0, size.x * 0.28))
		var pos := Vector2(0.0, size.y - maxf(2.0, size.y * 0.08))
		draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - maxf(3.0, size.x * 0.08), fs, 5, Color(0.02, 0.05, 0.11, 0.95))
		draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - maxf(3.0, size.x * 0.08), fs, Color("#fff3c4"))
