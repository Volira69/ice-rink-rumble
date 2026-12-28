class_name GameHud
extends CanvasLayer
## All UI is built in code: menu, HUD, level-up cards, pause and game over.
## The layer always processes, so it also handles keyboard input while the
## SceneTree is paused by a level-up, pause menu or game over screen.

signal start_requested
signal upgrade_chosen(index: int)
signal resume_requested
signal restart_requested
signal menu_requested
signal pause_requested
signal chest_choice_chosen(index: int)
signal merchant_purchase_requested(index: int)
signal merchant_closed
signal microwave_exchange_requested(index: int)
signal ui_sound(kind: String)
signal settings_changed(key: String, value: Variant)

const C_WHITE := Color("#f4faff")
const C_MUTED := Color("#a9c8e2")
const C_CYAN := Color("#7fe3ff")
const C_GOLD := Color("#ffd166")
const C_RED := Color("#ff596e")
const C_GREEN := Color("#59e58a")
const C_BG := Color("#0a1b33")
const C_BG_LIGHT := Color("#122c50")

const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.12, 0.17, 1.0);
void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p * vec2(1.05, 1.18));
	float v = smoothstep(0.40, 0.94, d);
	COLOR = vec4(tint.rgb, clamp(v * strength, 0.0, 1.0));
}
"""

var main
var _hud_refresh_accum := 0.0
var title_font: Font
var body_font: Font
var bold_font: FontVariation

var root: Control
var hud_root: Control
var menu_overlay: Control
var levelup_overlay: Control
var gameover_overlay: Control
var pause_overlay: Control
var _pause_before_meta := false
var chest_overlay: Control
var merchant_overlay: Control

# HUD widgets
var timer_panel: PanelContainer
var timer_panel_style: StyleBoxFlat
var timer_label: Label
var phase_label: Label
var scale_label: Label
var hp_bar: ProgressBar
var hp_fill_style: StyleBoxFlat
var hp_label: Label
var shield_wrap: Control
var shield_bar: ProgressBar
var shield_fill_style: StyleBoxFlat
var shield_label: Label
var xp_bar: ProgressBar
var xp_label: Label
var stamina_bar: ProgressBar
var stamina_fill_style: StyleBoxFlat
var stamina_label: Label
var level_label: Label
var kills_value: Label
var enemies_value: Label
var phase_value: Label
var combo_value: Label
var dps_value: Label
var status_label: Label
var minimap: Minimap
var full_minimap: Minimap
var restart_progress_circle: Label
var pulse_rect: ColorRect

# Compact weapon badge under the HP bar and the passive item tray.
var hero_name_panel_label: Label
var weapon_badge: ItemIcon
var weapon_badge_name: Label
var weapon_badge_sub: Label
var equipment_badge: ItemIcon
var equipment_badge_name: Label
var equipment_badge_sub: Label
var _equip_visual_key := ""
var item_badge: ItemIcon
var pause_weapon_title: Label
var _item_badge_tween: Tween
var tray_panel: PanelContainer
var low_hp_vignette_rect: ColorRect
var item_tray: HBoxContainer
var tray_empty_label: Label
var _tray_icons: Dictionary = {}
var item_tooltip: PanelContainer
var tooltip_title: Label
var tooltip_meta: Label
var tooltip_desc: Label
var heal_flash: ColorRect
var heal_flash_tween: Tween
var heal_popup: Label
var heal_popup_tween: Tween

# Overlays / effects
var vignette_rect: ColorRect
var vignette_material: ShaderMaterial
var flash_rect: ColorRect
var flash_tween: Tween
var vignette_flash := 0.0
var phase2_pulse := 0.0
var phase2_active := false

# Level-up widgets
var chest_cards_box: HBoxContainer
var chest_reroll_btn: Button
var chest_title: Label
var chest_subtitle: Label
var chest_choice_options: Array = []
var chest_buttons: Array[Button] = []
var upgrade_cards_box: HBoxContainer
var upgrade_title: Label
var upgrade_subtitle: Label
var upgrade_buttons: Array[Button] = []
var upgrade_choices: Array = []
var upgrade_display_level := 1

# Game-over widgets
var gameover_time_value: Label
var gameover_level_value: Label
var gameover_kills_value: Label
var gameover_extra_label: Label
var gameover_title_label: Label
var gameover_sub_label: Label

# Menu widgets
var menu_start_button: Button
var menu_fish_label: Label

# Toast (reward / boss / achievement messages during a run)
var toast_layer: Control
var toast_panel: PanelContainer
var toast_title: Label
var toast_name: Label
var toast_desc: Label
var toast_tween: Tween

# Achievement toast queue (shown one by one, never blocks gameplay).
var achievement_toast_panel: PanelContainer
var achievement_toast_label: Label
var achievement_toast_reward: Label
var achievement_toast_queue: Array = []
var achievement_toast_timer := 0.0
var achievement_toast_active := false
var _achievement_toast_current: Dictionary = {}

# Penguin comment bubble.
var penguin_comment_panel: PanelContainer
var penguin_comment_label: Label
var penguin_comment_timer := 0.0

# Meta overlays
var shop_overlay: Control
var shop_body: VBoxContainer
var shop_fish_label: Label
var shop_tab := "items"
var heroes_overlay: Control
var heroes_body: VBoxContainer
var achievements_overlay: Control
var achievements_body: VBoxContainer
var settings_overlay: Control
var settings_body: VBoxContainer
var settings_value_labels: Dictionary = {}

# Pause menu info blocks.
var pause_weapon_box: VBoxContainer
var pause_hero_box: VBoxContainer
var pause_arsenal_box: VBoxContainer
var pause_items_box: VBoxContainer

# Game-over extra lines
var gameover_record_label: Label
var gameover_reward_label: Label
var gameover_ach_label: Label

# Coins, interaction prompt and merchant shop.
var coins_value: Label
var interact_panel: PanelContainer
var interact_label: Label
var _interact_text := ""
var merchant_title: Label
var merchant_subtitle: Label
var merchant_cards_box: HBoxContainer
var merchant_status: Label
var merchant_buttons: Array[Button] = []
var microwave_scroll: ScrollContainer
var microwave_grid: GridContainer
var microwave_mode := false
var _shop_item_buttons := {}
var _shop_balance_label: Label
var _shop_items_tab: Button
var _shop_weapons_tab: Button
var _hero_preview_id := ""
var _hero_preview_yaw := 0.0
var _hero_dragging := false
var _hero_model_holder: Node3D
var _hero_viewport: SubViewport
var merchant_offers: Array = []
var stats_dock: PanelContainer
var stats_dock_box: VBoxContainer
var boss_panel: PanelContainer
var boss_name_label: Label
var boss_hp_bar: ProgressBar
var boss_fill_style: StyleBoxFlat
var tray_row_a: HBoxContainer
var tray_row_b: HBoxContainer
var tray_row_c: HBoxContainer
var tray_row_d: HBoxContainer
var _tray_order: Array = []
var interact_key_panel: PanelContainer
var interact_key_label: Label


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	title_font = load("res://assets/fonts/RussoOne-Regular.ttf")
	body_font = load("res://assets/fonts/Nunito.ttf")
	bold_font = FontVariation.new()
	bold_font.base_font = body_font
	bold_font.variation_embolden = 0.55

	root = Control.new()
	root.name = "Root"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_effects()
	_build_hud()
	_build_toast()
	_build_interact_prompt()
	_build_menu()
	_build_levelup()
	_build_chest_choice()
	_build_merchant_choice()
	_build_pause()
	_build_gameover()
	_build_meta_overlays()
	_build_achievement_toast()
	_build_penguin_comment()
	_build_stats_dock()
	show_menu()


# ===========================================================================
# Style helpers
# ===========================================================================

func _style(bg: Color, border: Color, radius: int = 18, border_width: int = 2, pad: int = 14, shadow: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(float(pad))
	if shadow:
		sb.shadow_color = Color(0.0, 0.02, 0.08, 0.32)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0, 5)
	return sb


func _label(text_value: String, font: Font, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_value
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _outline(lbl: Label, color: Color, size: int = 8, shadow_color: Color = Color(0, 0.03, 0.1, 0.55), shadow_y: int = 4) -> void:
	lbl.add_theme_color_override("font_outline_color", color)
	lbl.add_theme_constant_override("outline_size", size)
	lbl.add_theme_color_override("font_shadow_color", shadow_color)
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", shadow_y)


func _apply_button_theme(btn: Button, bg: Color, hover_bg: Color, border: Color, fg: Color, font: Font, font_size: int, radius: int = 18) -> void:
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_stylebox_override("normal", _style(bg, Color(border.r, border.g, border.b, 0.65), radius, 2, 12, true))
	btn.add_theme_stylebox_override("hover", _style(hover_bg, border, radius, 3, 12, true))
	btn.add_theme_stylebox_override("pressed", _style(hover_bg.darkened(0.18), border, radius, 3, 13, false))
	var focus := _style(Color(0, 0, 0, 0), Color(border.r, border.g, border.b, 0.0), radius, 0, 12, false)
	btn.add_theme_stylebox_override("focus", focus)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _chip(text_value: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := _style(Color(0.06, 0.15, 0.28, 0.72), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.28), 10, 1, 8, false)
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	sb.content_margin_left = 11.0
	sb.content_margin_right = 11.0
	panel.add_theme_stylebox_override("panel", sb)
	var lbl := _label(text_value, body_font, 14, C_MUTED)
	panel.add_child(lbl)
	return panel


func _vbox(parent: Node, sep: int = 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", sep)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


func _hbox(parent: Node, sep: int = 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", sep)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


# ===========================================================================
# Screen effects
# ===========================================================================

func _build_effects() -> void:
	# Subtle red screen pulse synced to the phase-2 timer; sits below other effects.
	pulse_rect = ColorRect.new()
	pulse_rect.name = "PhasePulse"
	pulse_rect.color = Color("#ff2438")
	pulse_rect.modulate = Color(1, 1, 1, 0)
	pulse_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pulse_rect)
	pulse_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	vignette_rect = ColorRect.new()
	vignette_rect.name = "DamageVignette"
	vignette_rect.color = Color.WHITE
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = VIGNETTE_SHADER
	vignette_material = ShaderMaterial.new()
	vignette_material.shader = shader
	vignette_material.set_shader_parameter("strength", 0.0)
	vignette_rect.material = vignette_material
	root.add_child(vignette_rect)
	vignette_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Green level-up heal flash, drawn under the red hit flash.
	heal_flash = ColorRect.new()
	heal_flash.name = "HealFlash"
	heal_flash.color = Color("#54f08a")
	heal_flash.modulate = Color(1, 1, 1, 0)
	heal_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(heal_flash)
	heal_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	flash_rect = ColorRect.new()
	flash_rect.name = "RedFlash"
	flash_rect.color = Color("#ff2438")
	flash_rect.modulate = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Floating "+N HP" popup for level-up heal (sits next to the hero panel).
	heal_popup = _label("", title_font, 30, Color("#8dffb0"))
	heal_popup.name = "HealPopup"
	heal_popup.position = Vector2(414, 76)
	heal_popup.visible = false
	_outline(heal_popup, Color(0.02, 0.09, 0.06, 0.92), 7, Color(0, 0, 0, 0), 0)
	root.add_child(heal_popup)


func flash_red(strength: float = 0.65, duration: float = 0.8) -> void:
	if flash_tween and flash_tween.is_valid():
		flash_tween.kill()
	flash_rect.modulate = Color(1, 1, 1, 0)
	flash_tween = create_tween()
	flash_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flash_tween.tween_property(flash_rect, "modulate:a", clampf(strength, 0.0, 1.0), 0.06)
	flash_tween.tween_property(flash_rect, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func trigger_damage_flash() -> void:
	vignette_flash = 0.85


func flash_heal() -> void:
	if heal_flash == null:
		return
	if heal_flash_tween != null and heal_flash_tween.is_valid():
		heal_flash_tween.kill()
	heal_flash.modulate = Color(1, 1, 1, 0)
	heal_flash_tween = create_tween()
	heal_flash_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	heal_flash_tween.tween_property(heal_flash, "modulate:a", 0.30, 0.08)
	heal_flash_tween.tween_property(heal_flash, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func show_levelup_heal(amount: int) -> void:
	if heal_popup == null or amount <= 0:
		return
	if heal_popup_tween != null and heal_popup_tween.is_valid():
		heal_popup_tween.kill()
	heal_popup.text = "+%d HP" % amount
	heal_popup.position = Vector2(414, 88)
	heal_popup.modulate = Color(1, 1, 1, 1)
	heal_popup.visible = true
	heal_popup_tween = create_tween()
	heal_popup_tween.set_parallel(true)
	heal_popup_tween.tween_property(heal_popup, "position:y", 46.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	heal_popup_tween.tween_property(heal_popup, "modulate:a", 0.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	heal_popup_tween.chain().tween_callback(func() -> void: heal_popup.visible = false)


func set_phase_two(active: bool) -> void:
	phase2_active = active
	phase2_pulse = 0.0


# ===========================================================================
# In-game HUD
# ===========================================================================

func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.name = "Hud"
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud_root)
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Low-HP vignette + frost (drawn on top of gameplay, below overlays).
	low_hp_vignette_rect = ColorRect.new()
	low_hp_vignette_rect.name = "LowHpVignette"
	low_hp_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low_hp_vignette_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	low_hp_vignette_rect.color = Color(0, 0, 0, 0)
	low_hp_vignette_rect.z_index = 5
	var vsh := Shader.new()
	vsh.code = """
shader_type canvas_item;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float frost : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	float v = smoothstep(0.35, 0.95, d);
	vec3 red = vec3(0.9, 0.1, 0.15);
	vec3 ice = vec3(0.7, 0.85, 1.0);
	vec3 col = mix(red, ice, frost);
	COLOR = vec4(col, v * intensity * 0.75);
}
"""
	var vmat := ShaderMaterial.new()
	vmat.shader = vsh
	low_hp_vignette_rect.material = vmat
	low_hp_vignette_rect.visible = true
	hud_root.add_child(low_hp_vignette_rect)

	# --- top-left: hero panel
	var hero_panel := PanelContainer.new()
	hero_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.09, 0.19, 0.85), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.4), 14, 2, 10))
	hero_panel.position = Vector2(20, 16)
	hero_panel.custom_minimum_size = Vector2(312, 0)
	hud_root.add_child(hero_panel)
	var hero_box := _vbox(hero_panel, 5)

	var hero_top := _hbox(hero_box, 6)
	var hero_name := _label("ПИНГВИН", title_font, 17, C_WHITE)
	hero_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_top.add_child(hero_name)
	hero_name_panel_label = hero_name
	level_label = _label("УР. 1", title_font, 17, C_GOLD)
	hero_top.add_child(level_label)

	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(0, 17)
	hp_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_box.add_child(hp_wrap)
	hp_bar = ProgressBar.new()
	hp_bar.min_value = 0
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.02, 0.05, 0.11, 0.85)
	hp_bg.set_corner_radius_all(10)
	hp_fill_style = StyleBoxFlat.new()
	hp_fill_style.bg_color = C_GREEN
	hp_fill_style.set_corner_radius_all(10)
	hp_bar.add_theme_stylebox_override("background", hp_bg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill_style)
	hp_wrap.add_child(hp_bar)
	hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_label = _label("100 / 100", bold_font, 12, Color.WHITE)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_outline(hp_label, Color(0.02, 0.05, 0.12, 0.95), 4, Color(0, 0, 0, 0), 0)
	hp_wrap.add_child(hp_label)
	hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Shield bar right under HP: visible only when the hero has a shield.
	shield_wrap = Control.new()
	shield_wrap.custom_minimum_size = Vector2(0, 14)
	shield_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shield_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_wrap.visible = false
	hero_box.add_child(shield_wrap)
	shield_bar = ProgressBar.new()
	shield_bar.min_value = 0
	shield_bar.max_value = 100
	shield_bar.value = 0
	shield_bar.show_percentage = false
	shield_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shield_bg := StyleBoxFlat.new()
	shield_bg.bg_color = Color(0.02, 0.05, 0.11, 0.85)
	shield_bg.set_corner_radius_all(7)
	shield_fill_style = StyleBoxFlat.new()
	shield_fill_style.bg_color = C_CYAN
	shield_fill_style.set_corner_radius_all(7)
	shield_bar.add_theme_stylebox_override("background", shield_bg)
	shield_bar.add_theme_stylebox_override("fill", shield_fill_style)
	shield_wrap.add_child(shield_bar)
	shield_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shield_label = _label("ЩИТ 0 / 0", bold_font, 11, Color.WHITE)
	shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shield_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_outline(shield_label, Color(0.02, 0.05, 0.12, 0.95), 3, Color(0, 0, 0, 0), 0)
	shield_wrap.add_child(shield_label)
	shield_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var xp_wrap := Control.new()
	xp_wrap.custom_minimum_size = Vector2(0, 16)
	xp_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_box.add_child(xp_wrap)
	xp_bar = ProgressBar.new()
	xp_bar.min_value = 0
	xp_bar.max_value = 100
	xp_bar.value = 0
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.02, 0.05, 0.11, 0.85)
	xp_bg.set_corner_radius_all(8)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = C_CYAN
	xp_fill.set_corner_radius_all(8)
	xp_bar.add_theme_stylebox_override("background", xp_bg)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)
	xp_wrap.add_child(xp_bar)
	xp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_label = _label("ОПЫТ 0 / 100", bold_font, 11, Color.WHITE)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_outline(xp_label, Color(0.02, 0.05, 0.12, 0.95), 4, Color(0, 0, 0, 0), 0)
	xp_wrap.add_child(xp_label)
	xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Stamina bar directly under the health / XP bars.
	var stamina_wrap := Control.new()
	stamina_wrap.custom_minimum_size = Vector2(0, 16)
	stamina_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stamina_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_box.add_child(stamina_wrap)
	stamina_bar = ProgressBar.new()
	stamina_bar.min_value = 0
	stamina_bar.max_value = 100
	stamina_bar.value = 100
	stamina_bar.show_percentage = false
	stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_bg := StyleBoxFlat.new()
	st_bg.bg_color = Color(0.02, 0.05, 0.11, 0.85)
	st_bg.set_corner_radius_all(7)
	stamina_fill_style = StyleBoxFlat.new()
	stamina_fill_style.bg_color = C_GOLD
	stamina_fill_style.set_corner_radius_all(7)
	stamina_bar.add_theme_stylebox_override("background", st_bg)
	stamina_bar.add_theme_stylebox_override("fill", stamina_fill_style)
	stamina_wrap.add_child(stamina_bar)
	stamina_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stamina_label = _label("СТАМИНА 100", bold_font, 11, Color.WHITE)
	stamina_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamina_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_outline(stamina_label, Color(0.02, 0.05, 0.12, 0.95), 3, Color(0, 0, 0, 0), 0)
	stamina_wrap.add_child(stamina_label)
	stamina_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Compact weapon badge: one icon under the HP bar with an xN badge.
	var badge_row := _hbox(hero_box, 9)
	weapon_badge = ItemIcon.new()
	badge_row.add_child(weapon_badge)
	weapon_badge.setup("fish", Color("#ffd166"), Color("#ffd166"), 52.0)
	weapon_badge.set_meta_text("Рыбомёт", "Автоприцел на ближайшего врага. Стреляет сам по КД.", "ОРУЖИЕ")
	weapon_badge.hover_started.connect(_on_tray_icon_hover)
	weapon_badge.hover_ended.connect(_on_tray_icon_unhover)
	var badge_text_box := _vbox(badge_row, 0)
	badge_text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge_text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	weapon_badge_name = _label("РЫБОМЁТ", title_font, 15, C_GOLD)
	badge_text_box.add_child(weapon_badge_name)
	weapon_badge_sub = _label("Оружий: 1  •  автоатака", body_font, 12, C_MUTED)
	badge_text_box.add_child(weapon_badge_sub)

	# Equipment slot badge under the weapon badge (one equipment per run).
	var equip_row := _hbox(hero_box, 9)
	equipment_badge = ItemIcon.new()
	equip_row.add_child(equipment_badge)
	equipment_badge.setup("max_hp", C_CYAN, C_CYAN, 46.0)
	equipment_badge.visible = false
	equipment_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	equipment_badge.hover_started.connect(_on_tray_icon_hover)
	equipment_badge.hover_ended.connect(_on_tray_icon_unhover)
	var equip_text_box := _vbox(equip_row, 0)
	equip_text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip_text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	equipment_badge_name = _label("СНАРЯЖЕНИЕ", title_font, 13, C_MUTED)
	equip_text_box.add_child(equipment_badge_name)
	equipment_badge_sub = _label("Снаряжение: нет — бери на новом уровне", body_font, 12, C_MUTED)
	equip_text_box.add_child(equipment_badge_sub)

	item_badge = null

	# Status line for slow / poison (hidden when there are no active effects).
	status_label = _label("", bold_font, 13, C_CYAN)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.visible = false
	hero_box.add_child(status_label)

	# --- top-centre: phase timer (only the time, no frame) ---
	timer_panel = PanelContainer.new()
	timer_panel_style = _style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 0, false)
	timer_panel.add_theme_stylebox_override("panel", timer_panel_style)
	timer_panel.anchor_left = 0.5
	timer_panel.anchor_right = 0.5
	timer_panel.offset_left = -110
	timer_panel.offset_right = 110
	timer_panel.offset_top = 8
	timer_panel.offset_bottom = 56
	timer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(timer_panel)
	var timer_box := _vbox(timer_panel, 0)
	timer_box.alignment = BoxContainer.ALIGNMENT_CENTER
	# Kept for internal logic but not shown on screen.
	phase_label = _label("", title_font, 10, C_CYAN)
	phase_label.visible = false
	scale_label = _label("", bold_font, 10, C_MUTED)
	scale_label.visible = false
	timer_label = _label("01м 00с", title_font, 30, C_WHITE)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(timer_label, Color(0.02, 0.05, 0.12, 0.9), 6, Color(0, 0, 0, 0), 0)
	timer_box.add_child(timer_label)

	# Boss / miniboss health bar under the timer (hidden when no boss is alive).
	boss_panel = PanelContainer.new()
	boss_panel.name = "BossBar"
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_right = 0.5
	boss_panel.offset_left = -165
	boss_panel.offset_right = 165
	boss_panel.offset_top = 102
	boss_panel.offset_bottom = 144
	boss_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.09, 0.19, 0.85), Color(1.0, 0.55, 0.25, 0.55), 12, 2, 5))
	hud_root.add_child(boss_panel)
	var boss_box := _vbox(boss_panel, 2)
	boss_name_label = _label("", title_font, 13, Color("#ffd166"))
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(boss_name_label)
	var boss_wrap := Control.new()
	boss_wrap.custom_minimum_size = Vector2(0, 11)
	boss_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(boss_wrap)
	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.show_percentage = false
	boss_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var boss_bg := StyleBoxFlat.new()
	boss_bg.bg_color = Color(0.02, 0.05, 0.11, 0.7)
	boss_bg.set_corner_radius_all(6)
	boss_fill_style = StyleBoxFlat.new()
	boss_fill_style.bg_color = Color("#ff7a4a")
	boss_fill_style.set_corner_radius_all(6)
	boss_hp_bar.add_theme_stylebox_override("background", boss_bg)
	boss_hp_bar.add_theme_stylebox_override("fill", boss_fill_style)
	boss_wrap.add_child(boss_hp_bar)
	boss_hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	boss_panel.visible = false

	# --- top-right: minimap + counters
	var map_panel := PanelContainer.new()
	map_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.09, 0.19, 0.88), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.28), 18, 2, 13))
	map_panel.anchor_left = 1.0
	map_panel.anchor_right = 1.0
	map_panel.offset_left = -228
	map_panel.offset_right = -24
	map_panel.offset_top = 20
	map_panel.offset_bottom = 244
	map_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(map_panel)
	var map_box := _vbox(map_panel, 2)
	var map_head := _hbox(map_box, 6)
	var map_caption := _label("МИНИ-КАРТА", title_font, 12, C_CYAN)
	map_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_head.add_child(map_caption)
	minimap = Minimap.new()
	minimap.main = main
	minimap.custom_minimum_size = Vector2(176, 176)
	minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	minimap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_box.add_child(minimap)

	# Full-screen overlay minimap - shown when Tab is held
	full_minimap = Minimap.new()
	full_minimap.main = main
	full_minimap.custom_minimum_size = Vector2(0, 0)
	full_minimap.anchor_left = 0.0
	full_minimap.anchor_right = 1.0
	full_minimap.anchor_top = 0.0
	full_minimap.anchor_bottom = 1.0
	full_minimap.position = Vector2.ZERO
	full_minimap.visible = false
	full_minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	full_minimap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	full_minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	full_minimap.z_index = 20
	hud_root.add_child(full_minimap)

	# Restart progress indicator - shown when R is held for 5 seconds.
	restart_progress_circle = Label.new()
	restart_progress_circle.anchor_left = 0.5
	restart_progress_circle.anchor_right = 0.5
	restart_progress_circle.anchor_top = 0.5
	restart_progress_circle.anchor_bottom = 0.5
	restart_progress_circle.offset_left = -80
	restart_progress_circle.offset_right = 80
	restart_progress_circle.offset_top = -20
	restart_progress_circle.offset_bottom = 20
	restart_progress_circle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	restart_progress_circle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	restart_progress_circle.add_theme_font_size_override("font_size", 24)
	restart_progress_circle.add_theme_color_override("font_color", Color("#7fd8ff"))
	restart_progress_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	restart_progress_circle.visible = false
	hud_root.add_child(restart_progress_circle)


	# Coins: only the dollar sign and the amount, no frame.
	var coins_row := HBoxContainer.new()
	coins_row.name = "CoinsRow"
	coins_row.add_theme_constant_override("separation", 4)
	coins_row.alignment = BoxContainer.ALIGNMENT_END
	coins_row.anchor_left = 1.0
	coins_row.anchor_right = 1.0
	coins_row.offset_left = -350
	coins_row.offset_right = -238
	coins_row.offset_top = 24
	coins_row.offset_bottom = 58
	coins_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(coins_row)
	var coin_sign := _label("$", title_font, 22, Color("#ffe066"))
	_outline(coin_sign, Color(0.02, 0.05, 0.12, 0.9), 5, Color(0, 0, 0, 0), 0)
	coins_row.add_child(coin_sign)
	coins_value = _label("0", title_font, 22, Color("#ffe066"))
	_outline(coins_value, Color(0.02, 0.05, 0.12, 0.9), 5, Color(0, 0, 0, 0), 0)
	coins_row.add_child(coins_value)

	# --- bottom-centre: passive item tray (12 per row, up to 2 rows, centered)
	tray_panel = PanelContainer.new()
	tray_panel.name = "ItemTray"
	tray_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.09, 0.19, 0.68), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.24), 14, 2, 6))
	tray_panel.anchor_left = 0.5
	tray_panel.anchor_right = 0.5
	tray_panel.anchor_top = 1.0
	tray_panel.anchor_bottom = 1.0
	tray_panel.offset_left = -270
	tray_panel.offset_right = 270
	tray_panel.offset_top = -114
	tray_panel.offset_bottom = -12
	tray_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_panel.visible = false
	hud_root.add_child(tray_panel)
	var tray_rows := VBoxContainer.new()
	tray_rows.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_rows.add_theme_constant_override("separation", 3)
	tray_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_panel.add_child(tray_rows)
	tray_empty_label = _label("ПРЕДМЕТЫ ИЗ СУНДУКОВ: Пока пусто", bold_font, 12, Color(0.70, 0.82, 0.93, 0.75))
	tray_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tray_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tray_empty_label.visible = false
	tray_row_a = HBoxContainer.new()
	tray_row_a.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_row_a.add_theme_constant_override("separation", 5)
	tray_row_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_row_a.visible = false
	tray_rows.add_child(tray_row_a)
	tray_row_b = HBoxContainer.new()
	tray_row_b.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_row_b.add_theme_constant_override("separation", 5)
	tray_row_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_row_b.visible = false
	tray_rows.add_child(tray_row_b)
	for rowvar in ["c", "d"]:
		pass
	tray_row_c = HBoxContainer.new()
	tray_row_c.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_row_c.add_theme_constant_override("separation", 5)
	tray_row_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_row_c.visible = false
	tray_rows.add_child(tray_row_c)
	tray_row_d = HBoxContainer.new()
	tray_row_d.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_row_d.add_theme_constant_override("separation", 5)
	tray_row_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_row_d.visible = false
	tray_rows.add_child(tray_row_d)

	# Floating tooltip for tray / weapon icons (hidden until hover).
	item_tooltip = PanelContainer.new()
	item_tooltip.name = "ItemTooltip"
	item_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item_tooltip.visible = false
	item_tooltip.z_index = 50
	item_tooltip.custom_minimum_size = Vector2(280, 0)
	root.add_child(item_tooltip)
	var tt_box := _vbox(item_tooltip, 2)
	tooltip_title = _label("", title_font, 17, C_WHITE)
	tt_box.add_child(tooltip_title)
	tooltip_meta = _label("", title_font, 13, C_GOLD)
	tt_box.add_child(tooltip_meta)
	tooltip_desc = _label("", body_font, 13, Color("#d9ebfb"))
	tooltip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tooltip_desc.custom_minimum_size = Vector2(262, 0)
	tt_box.add_child(tooltip_desc)

	# Controls hint moved to the pause menu (bottom).


# ===========================================================================
# Main menu
# ===========================================================================

func _build_menu() -> void:
	menu_overlay = Control.new()
	menu_overlay.name = "Menu"
	menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(menu_overlay)
	menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# left-to-right dark fade so the 3D hero stays visible on the right
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([
		Color(0.025, 0.06, 0.13, 0.97), Color(0.025, 0.07, 0.15, 0.9),
		Color(0.025, 0.08, 0.16, 0.46), Color(0.025, 0.08, 0.16, 0.0),
	])
	gradient.offsets = PackedFloat32Array([0.0, 0.43, 0.62, 0.78])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = gradient
	grad_tex.width = 256
	grad_tex.height = 4
	grad_tex.fill_from = Vector2(0, 0)
	grad_tex.fill_to = Vector2(1, 0)
	var fade := TextureRect.new()
	fade.texture = grad_tex
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_overlay.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# soft bottom shade for readability
	var bottom_shade := Gradient.new()
	bottom_shade.colors = PackedColorArray([Color(0.02, 0.05, 0.11, 0.0), Color(0.02, 0.05, 0.11, 0.72)])
	bottom_shade.offsets = PackedFloat32Array([0.0, 1.0])
	var bst := GradientTexture2D.new()
	bst.gradient = bottom_shade
	bst.width = 4
	bst.height = 128
	bst.fill_from = Vector2(0, 0)
	bst.fill_to = Vector2(0, 1)
	var bottom_rect := TextureRect.new()
	bottom_rect.texture = bst
	bottom_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom_rect.stretch_mode = TextureRect.STRETCH_SCALE
	bottom_rect.anchor_left = 0.0
	bottom_rect.anchor_right = 1.0
	bottom_rect.anchor_top = 0.72
	bottom_rect.anchor_bottom = 1.0
	bottom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_overlay.add_child(bottom_rect)

	var content := VBoxContainer.new()
	content.name = "MenuContent"
	content.add_theme_constant_override("separation", 6)
	content.position = Vector2(70, 32)
	content.size = Vector2(660, 656)
	menu_overlay.add_child(content)

	var badge := _label("АРЕНА ВЫЖИВАНИЯ  •  3D", title_font, 16, C_CYAN)
	content.add_child(badge)
	var title_a := _label("ЛЕДЯНОЙ", title_font, 86, C_WHITE)
	_outline(title_a, Color(0.03, 0.08, 0.18, 0.95), 10, Color(0.0, 0.02, 0.08, 0.55), 6)
	content.add_child(title_a)
	var title_b := _label("ПЕРЕПОЛОХ", title_font, 78, C_GOLD)
	_outline(title_b, Color(0.03, 0.08, 0.18, 0.95), 10, Color(0.0, 0.02, 0.08, 0.55), 6)
	content.add_child(title_b)

	var spacer_small := Control.new()
	spacer_small.custom_minimum_size = Vector2(0, 6)
	content.add_child(spacer_small)
	var tagline := _label("Пингвин. Рыбомёт. Бесконечная зима.", title_font, 24, C_WHITE)
	content.add_child(tagline)
	var desc := _label("Отбивайся от слизней, летучих мышей и каменных големов. Переживи первую минуту — а потом станет только хуже.", body_font, 18, C_MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(600, 0)
	content.add_child(desc)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	content.add_child(spacer)

	var start_row := HBoxContainer.new()
	start_row.add_theme_constant_override("separation", 16)
	start_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	content.add_child(start_row)
	menu_start_button = Button.new()
	menu_start_button.text = "В БОЙ!"
	menu_start_button.custom_minimum_size = Vector2(310, 74)
	_apply_button_theme(menu_start_button, C_GOLD, Color("#ffe08a"), Color("#fff3c4"), Color("#13213b"), title_font, 32, 20)
	menu_start_button.pressed.connect(func() -> void: start_requested.emit())
	start_row.add_child(menu_start_button)
	var enter_hint := _label("Enter — старт", body_font, 15, Color(0.82, 0.92, 1.0, 0.75))
	enter_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	start_row.add_child(enter_hint)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 8)
	content.add_child(spacer2)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 10)
	content.add_child(nav_row)
	nav_row.add_child(_menu_small_button("ГЕРОИ", _open_heroes))
	nav_row.add_child(_menu_small_button("МАГАЗИН", _open_shop))
	nav_row.add_child(_menu_small_button("ДОСТИЖЕНИЯ", _open_achievements))
	nav_row.add_child(_menu_small_button("НАСТРОЙКИ", _open_settings))

	var spacer_meta := Control.new()
	spacer_meta.custom_minimum_size = Vector2(0, 4)
	content.add_child(spacer_meta)
	menu_fish_label = _label("РЫБКИ: 0   •   РЕКОРД: 00м 00с", bold_font, 16, C_CYAN)
	content.add_child(menu_fish_label)

	var spacer_hints := Control.new()
	spacer_hints.custom_minimum_size = Vector2(0, 2)
	content.add_child(spacer_hints)

	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 9)
	content.add_child(hints)
	hints.add_child(_chip("WASD / стрелки — движение"))
	hints.add_child(_chip("Рыбомёт стреляет сам"))
	hints.add_child(_chip("1 / 2 / 3 — улучшения"))

	var spacer3 := Control.new()
	spacer3.custom_minimum_size = Vector2(0, 4)
	spacer3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer3)
	var footer := _label("Blender 4.3  •  Godot 4.8  •  low-poly 3D", body_font, 14, Color(0.75, 0.87, 0.97, 0.62))
	content.add_child(footer)


func _menu_small_button(text_value: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text_value
	btn.custom_minimum_size = Vector2(152, 46)
	btn.focus_mode = Control.FOCUS_NONE
	_apply_button_theme(btn, Color(0.08, 0.2, 0.37, 0.95), Color(0.11, 0.27, 0.48, 1.0), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.6), C_WHITE, title_font, 16, 10)
	btn.pressed.connect(callback)
	return btn


# ===========================================================================
# Level-up overlay
# ===========================================================================

func _build_levelup() -> void:
	levelup_overlay = Control.new()
	levelup_overlay.name = "LevelUp"
	levelup_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(levelup_overlay)
	levelup_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	levelup_overlay.visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.04, 0.09, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	levelup_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	levelup_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 0
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	upgrade_title = _label("НОВЫЙ УРОВЕНЬ!", title_font, 56, C_GOLD)
	upgrade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(upgrade_title, Color(0.03, 0.08, 0.18, 0.95), 8, Color(0.0, 0.02, 0.08, 0.5), 5)
	column.add_child(upgrade_title)
	upgrade_subtitle = _label("Выбери одно улучшение", bold_font, 20, C_WHITE)
	upgrade_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(upgrade_subtitle)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	column.add_child(gap)

	upgrade_cards_box = HBoxContainer.new()
	upgrade_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	upgrade_cards_box.add_theme_constant_override("separation", 20)
	upgrade_cards_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	upgrade_cards_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(upgrade_cards_box)

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	column.add_child(gap2)
	var hint := _label("Нажми карточку или клавишу 1 / 2 / 3", body_font, 16, Color(0.8, 0.9, 1.0, 0.72))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)


# ===========================================================================
# Chest reward choice (pick 1 of up to 3 cards)
# ===========================================================================

func _build_chest_choice() -> void:
	chest_overlay = Control.new()
	chest_overlay.name = "ChestChoice"
	chest_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(chest_overlay)
	chest_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chest_overlay.visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.04, 0.09, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	chest_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chest_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 0
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	chest_title = _label("", title_font, 1, C_GOLD)
	chest_title.visible = false
	chest_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(chest_title, Color(0.03, 0.08, 0.18, 0.95), 8, Color(0.0, 0.02, 0.08, 0.5), 5)
	column.add_child(chest_title)
	chest_subtitle = _label("Выбери одну из наград", bold_font, 20, C_WHITE)
	chest_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(chest_subtitle)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	column.add_child(gap)

	chest_cards_box = HBoxContainer.new()
	chest_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	chest_cards_box.add_theme_constant_override("separation", 20)
	chest_cards_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chest_cards_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(chest_cards_box)

	chest_reroll_btn = Button.new()
	chest_reroll_btn.text = "ПЕРЕРОЛЛ (5 рыбок)"
	chest_reroll_btn.custom_minimum_size = Vector2(200, 34)
	chest_reroll_btn.pressed.connect(func():
		if main != null and main.has_method("reroll_chest_choices"):
			main.reroll_chest_choices()
	)
	column.add_child(chest_reroll_btn)

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	column.add_child(gap2)
	var hint := _label("Нажми карточку или клавишу 1 / 2 / 3", body_font, 16, Color(0.8, 0.9, 1.0, 0.72))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)


func show_chest_choices(options: Array, rare: bool, item_counts: Dictionary = {}) -> void:
	chest_choice_options = options
	for child in chest_cards_box.get_children():
		child.queue_free()
	chest_buttons.clear()
	chest_title.text = "РЕДКИЙ СУНДУК!" if rare else "СУНДУК ОТКРЫТ!"
	chest_title.add_theme_color_override("font_color", Color("#ffd166") if rare else C_CYAN)
	var count := options.size()
	chest_subtitle.text = "Выбери одну награду" if count <= 1 else "Выбери одну из %d наград" % count
	for i in count:
		var btn := _make_chest_card(i, options[i], rare, item_counts)
		chest_cards_box.add_child(btn)
		chest_buttons.append(btn)
	chest_overlay.visible = true
	levelup_overlay.visible = false
	pause_overlay.visible = false
	gameover_overlay.visible = false
	hud_root.visible = true
	_fill_stats_dock()


func hide_chest_choices() -> void:
	if chest_overlay != null:
		chest_overlay.visible = false
	chest_choice_options = []


func _make_chest_card(index: int, option: Dictionary, rare: bool, item_counts: Dictionary) -> Button:
	var is_weapon := String(option.get("type", "")) == "weapon"
	var def: Dictionary = GameConfig.find_weapon(String(option["id"])) if is_weapon else GameConfig.find_item(String(option["id"]))
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	var accent: Color = def.get("accent", rarity["color"])
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(316, 352)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _style(Color(0.055, 0.14, 0.27, 0.97), Color(accent.r, accent.g, accent.b, 0.5), 24, 2, 0, true))
	btn.add_theme_stylebox_override("hover", _style(Color(0.075, 0.19, 0.36, 0.99), accent, 24, 4, 0, true))
	btn.add_theme_stylebox_override("pressed", _style(Color(0.04, 0.11, 0.22, 0.99), accent, 24, 4, 0, false))
	btn.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color(accent.r, accent.g, accent.b, 0.0), 24, 0, 0, false))
	btn.pressed.connect(_on_chest_card_pressed.bind(index))

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	btn.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := _vbox(margin, 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER

	var icon_center := CenterContainer.new()
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.custom_minimum_size = Vector2(0, 86)
	box.add_child(icon_center)
	var icon := ItemIcon.new()
	icon_center.add_child(icon)
	icon.setup(String(def.get("icon", "damage")), accent, rarity["color"], 84.0, String(option.get("weapon_id", option.get("equip_id", option.get("id", "")))))
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title_lbl := _label(String(def.get("title", "")), title_font, 23, C_WHITE)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.custom_minimum_size = Vector2(270, 0)
	box.add_child(title_lbl)

	var kind_text := "%s  •  %s" % ["ОРУЖИЕ" if is_weapon else "ПРЕДМЕТ", String(rarity["title"])]
	if rare:
		kind_text += "  •  РЕДКИЙ СУНДУК"
	var kind_lbl := _label(kind_text, bold_font, 14, Color("#ffd166") if rare else rarity["color"])
	kind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(kind_lbl)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	box.add_child(gap)

	var deltas: Array = option.get("deltas", [])
	if not deltas.is_empty():
		var dbox := _make_delta_box(deltas, 268.0, 86.0)
		dbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(dbox)
	else:
		var desc_lbl := _label(String(def.get("desc", "")), body_font, 18, Color("#d9ebfb"))
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.custom_minimum_size = Vector2(268, 86)
		desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(desc_lbl)

	if not is_weapon:
		var owned_count := int(item_counts.get(String(option["id"]), 0))
		if owned_count > 0:
			var owned_lbl := _label("Уже есть: x%d  →  станет x%d" % [owned_count, owned_count + 1], bold_font, 14, C_GREEN)
			owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(owned_lbl)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(flex)

	var pick_chip := PanelContainer.new()
	pick_chip.add_theme_stylebox_override("panel", _style(Color(accent.r, accent.g, accent.b, 0.16), Color(accent.r, accent.g, accent.b, 0.4), 12, 1, 7, false))
	pick_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pick_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pick_chip)
	var pick_lbl := _label("ВЫБРАТЬ  •  %d" % (index + 1), title_font, 15, accent)
	pick_chip.add_child(pick_lbl)
	return btn


func _on_chest_card_pressed(index: int) -> void:
	if chest_overlay == null or not chest_overlay.visible:
		return
	chest_choice_chosen.emit(index)


# ===========================================================================
# Stats dock: the "СТАТА" block shown on every paused screen
# ===========================================================================

func _build_stats_dock() -> void:
	stats_dock = PanelContainer.new()
	stats_dock.name = "StatsDock"
	stats_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_dock.add_theme_stylebox_override("panel", _style(Color(0.035, 0.09, 0.19, 0.82), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.45), 14, 2, 8, true))
	stats_dock.anchor_left = 0.0
	stats_dock.anchor_right = 0.0
	stats_dock.anchor_top = 0.5
	stats_dock.anchor_bottom = 0.5
	stats_dock.offset_left = 12
	stats_dock.offset_right = 236
	stats_dock.offset_top = 0
	stats_dock.offset_bottom = 0
	stats_dock.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(stats_dock)
	stats_dock_box = _vbox(stats_dock, 1)
	stats_dock.visible = false


func _fill_stats_dock() -> void:
	if stats_dock_box == null or main == null or main.player == null:
		return
	_clear_box(stats_dock_box)
	var head := _label("СТАТА", title_font, 18, C_GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_dock_box.add_child(head)
	_add_stats_section("ГЕРОЙ", ["max_hp", "regen", "armor", "shield", "shield_regen", "extra_jumps", "move_speed", "max_stamina", "luck", "pickup", "xp_mult"])
	_add_stats_section("ОРУЖИЕ", ["damage", "attack_speed", "projectiles", "pierce", "pierce_chance", "crit", "range", "projectile_speed"])
	stats_dock_box.add_child(_label("ЗАБЕГ", title_font, 12, C_CYAN))
	var eq_text := "нет"
	if main.player.equipment_id != "":
		var eq: Dictionary = GameConfig.find_equipment(main.player.equipment_id)
		eq_text = "%s ур.%d" % [String(eq.get("title", "")), main.player.equipment_level]
	_add_stats_line("Снаряжение", eq_text, C_WHITE)
	var weapon_count: int = 1 + (main.weapons.owned.size() if main.weapons != null else 0)
	_add_stats_line("Оружий", str(weapon_count), C_WHITE)
	_add_stats_line("Фаза", _phase_title_text(), C_WHITE)
	_add_stats_line("Монеты", str(main.coins), Color("#ffe066"))
	var swarm_pct: int = main.swarm_difficulty_percent()
	if swarm_pct > 0:
		_add_stats_line("Сложность", "+%d%%" % swarm_pct, Color("#ff8a6b"))


func _phase_title_text() -> String:
	if main == null:
		return "1 / 2"
	if main.final_wave_active:
		return "Финальная волна"
	if main.level >= GameConfig.LEVEL_COUNT and main.phase == 1 and not main.boss_defeated:
		return "Босс"
	return "%d / 2" % main.phase


func _add_stats_section(title_text: String, keys: Array) -> void:
	stats_dock_box.add_child(_label(title_text, title_font, 12, C_CYAN))
	for key in keys:
		var k := String(key)
		_add_stats_line(main._stat_label(k), main._stat_format(k, main._stat_value(k)), C_WHITE)


func _add_stats_line(caption: String, value: String, value_color: Color = C_WHITE) -> void:
	var row := _hbox(stats_dock_box, 6)
	var cap := _label(caption, bold_font, 12, C_MUTED)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.clip_text = true
	row.add_child(cap)
	row.add_child(_label(value, bold_font, 12, value_color))


## Rich "was -> will be" lines: label in gold, old value in white, new value in green.
func _make_delta_box(deltas: Array, width: float, min_height: float = 0.0) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.custom_minimum_size = Vector2(width, min_height)
	rtl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rtl.add_theme_font_override("normal_font", body_font)
	rtl.add_theme_font_override("bold_font", bold_font)
	rtl.add_theme_font_size_override("normal_font_size", 17)
	rtl.add_theme_font_size_override("bold_font_size", 17)
	rtl.add_theme_color_override("default_color", Color("#e8f4ff"))
	var lines: Array = []
	for d in deltas:
		lines.append("[center][color=#ffd166]%s:[/color] [color=#f4faff]%s[/color] [color=#ffd166]→[/color] [color=#59e58a]%s[/color][/center]" % [String(d.get("label", "")), String(d.get("old", "")), String(d.get("new", ""))])
	rtl.text = "\n".join(lines)
	return rtl


# ===========================================================================
# Interaction prompt (E key near a chest or the merchant) and merchant shop
# ===========================================================================

func _build_interact_prompt() -> void:
	interact_panel = PanelContainer.new()
	interact_panel.name = "InteractPrompt"
	interact_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interact_panel.anchor_left = 0.5
	interact_panel.anchor_right = 0.5
	interact_panel.anchor_top = 1.0
	interact_panel.anchor_bottom = 1.0
	interact_panel.offset_left = -330
	interact_panel.offset_right = 330
	interact_panel.offset_top = -154
	interact_panel.offset_bottom = -112
	hud_root.add_child(interact_panel)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interact_panel.add_child(row)
	interact_key_panel = PanelContainer.new()
	interact_key_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interact_key_panel.custom_minimum_size = Vector2(32, 30)
	interact_key_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(interact_key_panel)
	interact_key_label = _label("E", title_font, 17, Color("#13213b"))
	interact_key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interact_key_panel.add_child(interact_key_label)
	interact_label = _label("", title_font, 17, C_WHITE)
	interact_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(interact_label)
	interact_panel.visible = false


## Shows or hides the bottom-centre E hint. The E key is white when the action
## is available and red when it is not (for example, not enough coins).
func set_interact_prompt(text_value: String, can_do: bool = true) -> void:
	if interact_panel == null:
		return
	var key_col: Color = Color.WHITE if can_do else Color("#ff3b4e")
	var txt_col: Color = Color.WHITE if can_do else Color("#ffb3b8")
	if text_value == _interact_text:
		if text_value != "":
			_apply_interact_style(key_col, txt_col, can_do)
		return
	_interact_text = text_value
	interact_panel.visible = text_value != ""
	var shown := text_value
	if shown.begins_with("E — "):
		shown = shown.substr(4)
	interact_label.text = shown
	if text_value != "":
		_apply_interact_style(key_col, txt_col, can_do)


func _apply_interact_style(key_col: Color, txt_col: Color, can_do: bool) -> void:
	interact_key_panel.add_theme_stylebox_override("panel", _style(key_col, key_col, 7, 1, 3, false))
	interact_key_label.add_theme_color_override("font_color", Color("#13213b") if can_do else Color.WHITE)
	interact_label.add_theme_color_override("font_color", txt_col)
	interact_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.09, 0.19, 0.78), Color(key_col.r, key_col.g, key_col.b, 0.6), 14, 2, 8, true))


func _build_merchant_choice() -> void:
	merchant_overlay = Control.new()
	merchant_overlay.name = "MerchantShop"
	merchant_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(merchant_overlay)
	merchant_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	merchant_overlay.visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.04, 0.09, 0.8)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	merchant_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	merchant_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 0
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	merchant_title = _label("ЛАВКА ТОРГОВЦА", title_font, 52, C_GOLD)
	merchant_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(merchant_title, Color(0.03, 0.08, 0.18, 0.95), 8, Color(0.0, 0.02, 0.08, 0.5), 5)
	column.add_child(merchant_title)
	merchant_subtitle = _label("Пассивные предметы за монеты забега", bold_font, 20, C_WHITE)
	merchant_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(merchant_subtitle)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	column.add_child(gap)

	merchant_cards_box = HBoxContainer.new()
	merchant_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	merchant_cards_box.add_theme_constant_override("separation", 20)
	merchant_cards_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	merchant_cards_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(merchant_cards_box)

	microwave_scroll = ScrollContainer.new()
	microwave_scroll.custom_minimum_size = Vector2(920, 420)
	microwave_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	microwave_scroll.visible = false
	column.add_child(microwave_scroll)
	microwave_grid = GridContainer.new()
	microwave_grid.columns = 4
	microwave_grid.add_theme_constant_override("h_separation", 12)
	microwave_grid.add_theme_constant_override("v_separation", 10)
	microwave_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	microwave_scroll.add_child(microwave_grid)

	merchant_status = _label("", bold_font, 18, C_GREEN)
	merchant_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	merchant_status.custom_minimum_size = Vector2(0, 26)
	column.add_child(merchant_status)

	var buttons_row := HBoxContainer.new()
	buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(buttons_row)
	var leave_btn := Button.new()
	leave_btn.text = "УЙТИ  •  ESC"
	leave_btn.custom_minimum_size = Vector2(230, 46)
	leave_btn.focus_mode = Control.FOCUS_NONE
	_apply_button_theme(leave_btn, Color(0.08, 0.18, 0.34, 0.96), Color(0.11, 0.25, 0.45, 0.98), C_CYAN, C_WHITE, title_font, 18, 14)
	leave_btn.pressed.connect(func(): merchant_closed.emit())
	buttons_row.add_child(leave_btn)



func show_merchant(offers: Array, coins: int, item_counts: Dictionary = {}) -> void:
	microwave_mode = false
	merchant_overlay.visible = true
	merchant_title.text = "ЛАВКА ТОРГОВЦА"
	merchant_cards_box.visible = true
	if microwave_scroll != null:
		microwave_scroll.visible = false
	levelup_overlay.visible = false
	chest_overlay.visible = false
	pause_overlay.visible = false
	gameover_overlay.visible = false
	hud_root.visible = true
	set_interact_prompt("")
	set_merchant_status("", true)
	show_merchant_offers(offers, coins, item_counts)


func show_merchant_offers(offers: Array, coins: int, item_counts: Dictionary = {}) -> void:
	merchant_offers = offers
	for child in merchant_cards_box.get_children():
		child.queue_free()
	merchant_buttons.clear()
	merchant_subtitle.text = "Пассивные предметы за монеты  •  у тебя %d монет  •  клавиши 1 / 2 / 3, ESC — уйти" % coins
	for i in offers.size():
		var btn := _make_merchant_card(i, offers[i], coins, item_counts)
		merchant_cards_box.add_child(btn)
		merchant_buttons.append(btn)
	_fill_stats_dock()


## Exchange screen of the microwave: cards are the hero's passive items.
func show_microwave(offer_id: String, item_ids: Array, counts: Dictionary, left: int) -> void:
	microwave_mode = true
	merchant_overlay.visible = true
	levelup_overlay.visible = false
	chest_overlay.visible = false
	pause_overlay.visible = false
	gameover_overlay.visible = false
	hud_root.visible = true
	set_interact_prompt("")
	set_merchant_status("", true)
	merchant_title.text = "МИКРОВОЛОЧКА"
	var offer_def: Dictionary = GameConfig.find_item(offer_id)
	merchant_subtitle.text = "Отдай предмет и получи «%s»  •  обменов осталось: %d  •  кликни мышкой по предмету  •  ESC — уйти" % [String(offer_def.get("title", "?")), left]
	merchant_cards_box.visible = false
	if microwave_scroll != null:
		microwave_scroll.visible = true
	for child in microwave_grid.get_children():
		child.queue_free()
	merchant_buttons.clear()
	# Show offer item visibly at top.
	var offer_box := Control.new()
	offer_box.custom_minimum_size = Vector2(880, 90)
	microwave_grid.add_child(offer_box)
	var offer_hbox := _hbox(offer_box, 12)
	offer_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	var offer_icon := ItemIcon.new()
	offer_hbox.add_child(offer_icon)
	offer_icon.setup(String(offer_def.get("icon", "damage")), offer_def.get("accent", Color("#ffd166")), Color("#dbe9f7"), 64.0, offer_id)
	offer_icon.count = 1
	offer_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var offer_vbox := _vbox(offer_hbox, 2)
	offer_vbox.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var offer_title := _label(String(offer_def.get("title", "?")), title_font, 20, C_GOLD)
	offer_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	offer_vbox.add_child(offer_title)
	var offer_sub := _label(String(offer_def.get("desc", "")), body_font, 13, C_MUTED)
	offer_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	offer_vbox.add_child(offer_sub)
	if item_ids.is_empty():
		var empty_lbl := _label("У тебя нет пассивных предметов для обмена. Микроволновка ждёт, пока ты найдёшь сундук.", bold_font, 20, C_WHITE)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.custom_minimum_size = Vector2(880, 50)
		microwave_grid.add_child(empty_lbl)
	else:
		for i in item_ids.size():
			var item_id := String(item_ids[i])
			# Cannot trade the item you'll get — disable that card.
			var disabled := (item_id == offer_id)
			var btn := _make_microwave_card(i, item_id, counts, disabled)
			if disabled:
				btn.disabled = true
			# Exchange cards are chosen with a mouse click, never with keys.
			btn.mouse_filter = Control.MOUSE_FILTER_STOP
			microwave_grid.add_child(btn)
			merchant_buttons.append(btn)
	_fill_stats_dock()


func _make_microwave_card(index: int, item_id: String, item_counts: Dictionary, disabled: bool = false) -> Button:
	var def: Dictionary = GameConfig.find_item(item_id)
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	var accent: Color = def.get("accent", rarity["color"])
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(218, 250)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _style(Color(0.055, 0.14, 0.27, 0.97), Color(accent.r, accent.g, accent.b, 0.5), 18, 2, 0, true))
	btn.add_theme_stylebox_override("hover", _style(Color(0.075, 0.19, 0.36, 0.99), accent, 18, 4, 0, true))
	btn.add_theme_stylebox_override("pressed", _style(Color(0.04, 0.11, 0.22, 0.99), accent, 18, 4, 0, false))
	btn.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color(accent.r, accent.g, accent.b, 0.0), 18, 0, 0, false))
	btn.pressed.connect(_on_merchant_card_pressed.bind(index))
	btn.disabled = disabled

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	btn.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := _vbox(margin, 4)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon_center := CenterContainer.new()
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.custom_minimum_size = Vector2(0, 66)
	box.add_child(icon_center)
	var icon := ItemIcon.new()
	icon_center.add_child(icon)
	icon.setup(String(def.get("icon", "damage")), accent, rarity["color"], 62.0, item_id)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_lbl := _label(String(def.get("title", "")), title_font, 17, C_WHITE)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.custom_minimum_size = Vector2(194, 0)
	box.add_child(title_lbl)
	var kind_lbl := _label("x%d  •  %s" % [int(item_counts.get(item_id, 0)), String(rarity["title"])], bold_font, 12, rarity["color"])
	kind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(kind_lbl)
	var desc_lbl := _label(String(def.get("desc", "")), body_font, 13, C_MUTED)
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(194, 0)
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc_lbl)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", _style(Color(accent.r, accent.g, accent.b, 0.16), Color(accent.r, accent.g, accent.b, 0.45), 10, 1, 5, false))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(chip)
	var chip_lbl := _label("ОТДАТЬ  •  КЛИК", title_font, 13, accent)
	chip.add_child(chip_lbl)
	return btn


func set_merchant_status(text_value: String, ok: bool = true) -> void:
	if merchant_status == null:
		return
	merchant_status.text = text_value
	merchant_status.add_theme_color_override("font_color", C_GREEN if ok else Color("#ff8a8a"))


func hide_merchant() -> void:
	if merchant_overlay != null:
		merchant_overlay.visible = false
	merchant_offers = []
	microwave_mode = false


func _make_merchant_card(index: int, offer: Dictionary, coins: int, item_counts: Dictionary) -> Button:
	var item_id := String(offer.get("id", ""))
	var def: Dictionary = GameConfig.find_item(item_id)
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	var accent: Color = def.get("accent", rarity["color"])
	var price := int(offer.get("price", 0))
	var sold := bool(offer.get("sold", false))
	var affordable := coins >= price
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(310, 340)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = sold
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not sold else Control.CURSOR_ARROW
	btn.add_theme_stylebox_override("normal", _style(Color(0.055, 0.14, 0.27, 0.97), Color(accent.r, accent.g, accent.b, 0.5 if not sold else 0.2), 24, 2, 0, true))
	btn.add_theme_stylebox_override("hover", _style(Color(0.075, 0.19, 0.36, 0.99), accent, 24, 4, 0, true))
	btn.add_theme_stylebox_override("pressed", _style(Color(0.04, 0.11, 0.22, 0.99), accent, 24, 4, 0, false))
	btn.add_theme_stylebox_override("disabled", _style(Color(0.04, 0.09, 0.17, 0.9), Color(accent.r, accent.g, accent.b, 0.16), 24, 2, 0, false))
	btn.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color(accent.r, accent.g, accent.b, 0.0), 24, 0, 0, false))
	btn.pressed.connect(_on_merchant_card_pressed.bind(index))

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	btn.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := _vbox(margin, 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER

	var icon_center := CenterContainer.new()
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.custom_minimum_size = Vector2(0, 82)
	box.add_child(icon_center)
	var icon := ItemIcon.new()
	icon_center.add_child(icon)
	icon.setup(String(def.get("icon", "damage")), accent, rarity["color"], 80.0, item_id)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title_lbl := _label(String(def.get("title", "")), title_font, 22, C_WHITE)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.custom_minimum_size = Vector2(264, 0)
	box.add_child(title_lbl)

	var kind_lbl := _label("ПРЕДМЕТ  •  %s" % String(rarity["title"]), bold_font, 14, rarity["color"])
	kind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(kind_lbl)

	var m_deltas: Array = offer.get("deltas", [])
	if not m_deltas.is_empty():
		var dbox := _make_delta_box(m_deltas, 262.0, 80.0)
		box.add_child(dbox)
	else:
		var desc_lbl := _label(String(def.get("desc", "")), body_font, 17, Color("#d9ebfb"))
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.custom_minimum_size = Vector2(262, 80)
		desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(desc_lbl)

	var owned_count := int(item_counts.get(item_id, 0))
	if owned_count > 0:
		var owned_lbl := _label("Уже есть: x%d  →  станет x%d" % [owned_count, owned_count + 1], bold_font, 14, C_GREEN)
		owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(owned_lbl)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(flex)

	var chip_col: Color = C_MUTED if sold else (C_GOLD if affordable else Color("#ff8a8a"))
	var chip_text := "КУПЛЕНО" if sold else "%d МОНЕТ  •  КЛАВИША %d" % [price, index + 1]
	var price_chip := PanelContainer.new()
	price_chip.add_theme_stylebox_override("panel", _style(Color(chip_col.r, chip_col.g, chip_col.b, 0.16), Color(chip_col.r, chip_col.g, chip_col.b, 0.45), 12, 1, 7, false))
	price_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	price_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(price_chip)
	var price_lbl := _label(chip_text, title_font, 15, chip_col)
	price_chip.add_child(price_lbl)
	return btn


func _on_merchant_card_pressed(index: int) -> void:
	if merchant_overlay == null or not merchant_overlay.visible:
		return
	if microwave_mode:
		microwave_exchange_requested.emit(index)
	else:
		merchant_purchase_requested.emit(index)


func show_upgrade_choices(choices: Array, display_level: int, counts: Dictionary) -> void:
	upgrade_choices = choices
	upgrade_display_level = display_level
	for child in upgrade_cards_box.get_children():
		child.queue_free()
	upgrade_buttons.clear()
	upgrade_subtitle.text = "Уровень %d  •  выбери улучшение оружия или снаряжение" % display_level
	for i in choices.size():
		var upgrade: Dictionary = choices[i]
		var btn := _make_upgrade_card(i, upgrade, int(counts.get(upgrade["id"], 0)))
		upgrade_cards_box.add_child(btn)
		upgrade_buttons.append(btn)
	levelup_overlay.visible = true
	pause_overlay.visible = false
	chest_overlay.visible = false
	gameover_overlay.visible = false
	hud_root.visible = true
	if stats_dock != null:
		stats_dock.visible = false


func _make_upgrade_card(index: int, upgrade: Dictionary, taken: int) -> Button:
	var accent: Color = upgrade["accent"]
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(316, 352)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _style(Color(0.055, 0.14, 0.27, 0.97), Color(accent.r, accent.g, accent.b, 0.5), 24, 2, 0, true))
	btn.add_theme_stylebox_override("hover", _style(Color(0.075, 0.19, 0.36, 0.99), accent, 24, 4, 0, true))
	btn.add_theme_stylebox_override("pressed", _style(Color(0.04, 0.11, 0.22, 0.99), accent, 24, 4, 0, false))
	btn.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color(accent.r, accent.g, accent.b, 0.0), 24, 0, 0, false))
	btn.pressed.connect(_on_upgrade_pressed.bind(index))

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	btn.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := _vbox(margin, 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER

	var rarity: Dictionary = GameConfig.rarity_info(String(upgrade.get("rarity", "common")))
	var icon_center := CenterContainer.new()
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.custom_minimum_size = Vector2(0, 86)
	box.add_child(icon_center)
	var icon := ItemIcon.new()
	icon.setup(String(upgrade["icon"]), accent, rarity["color"], 84.0, String(upgrade.get("weapon_id", upgrade.get("equip_id", upgrade.get("id", "")))))
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_center.add_child(icon)

	var title_lbl := _label(String(upgrade["title"]), title_font, 23, C_WHITE)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.custom_minimum_size = Vector2(270, 0)
	box.add_child(title_lbl)
	var taken_line := ""
	if upgrade.has("subtitle"):
		taken_line = String(upgrade["subtitle"])
	else:
		var taken_text := "Взято: %d" % taken if taken > 0 else "Новое улучшение"
		taken_line = "%s  •  %s" % [String(rarity["title"]), taken_text]
	var taken_lbl := _label(taken_line, bold_font, 14, rarity["color"])
	taken_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(taken_lbl)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	box.add_child(gap)

	var up_deltas: Array = upgrade.get("deltas", [])
	if not up_deltas.is_empty():
		var dbox := _make_delta_box(up_deltas, 272.0, 86.0)
		box.add_child(dbox)
	else:
		var desc_lbl := _label(String(upgrade["desc"]), body_font, 18, Color("#d9ebfb"))
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.custom_minimum_size = Vector2(272, 86)
		desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(desc_lbl)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(flex)

	var pick_chip := PanelContainer.new()
	pick_chip.add_theme_stylebox_override("panel", _style(Color(accent.r, accent.g, accent.b, 0.16), Color(accent.r, accent.g, accent.b, 0.4), 12, 1, 7, false))
	pick_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pick_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pick_chip)
	var pick_lbl := _label("ВЫБРАТЬ  •  %d" % (index + 1), title_font, 15, accent)
	pick_chip.add_child(pick_lbl)
	return btn


func _on_upgrade_pressed(index: int) -> void:
	if not levelup_overlay.visible:
		return
	if index < 0 or index >= upgrade_choices.size():
		return
	upgrade_chosen.emit(index)


# ===========================================================================
# Pause overlay
# ===========================================================================

func _build_pause() -> void:
	pause_overlay = Control.new()
	pause_overlay.name = "Pause"
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.04, 0.09, 0.8)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Leave room for the left stats dock (ends at 236 px) so the two do not overlap.
	center.offset_left = 248

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.04, 0.1, 0.21, 0.95), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.4), 22, 2, 14))
	panel.custom_minimum_size = Vector2(860, 0)
	center.add_child(panel)
	var box := _vbox(panel, 8)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var head := _hbox(box, 12)
	var title := _label("ПАУЗА", title_font, 32, C_WHITE)
	_outline(title, Color(0.03, 0.08, 0.18, 0.95), 6, Color(0, 0, 0, 0), 0)
	head.add_child(title)
	var sub := _label("Пингвин переводит дух • таймер стоит", body_font, 13, C_MUTED)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(sub)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(columns)

	# Column 1: primary weapon stats.
	var col1 := _vbox(columns, 4)
	col1.custom_minimum_size = Vector2(262, 0)
	var c1_panel := _pause_card(col1)
	pause_weapon_title = _section_title("ОРУЖИЕ", C_GOLD)
	c1_panel.add_child(pause_weapon_title)
	pause_weapon_box = _vbox(c1_panel, 5)

	# Column 2: full arsenal. Hero stats live in the left stats dock only.
	var col2 := _vbox(columns, 8)
	col2.custom_minimum_size = Vector2(232, 0)
	var c2b_panel := _pause_card(col2)
	c2b_panel.add_child(_section_title("АРСЕНАЛ", C_CYAN))
	var arsenal_scroll := ScrollContainer.new()
	arsenal_scroll.custom_minimum_size = Vector2(210, 120)
	arsenal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arsenal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c2b_panel.add_child(arsenal_scroll)
	pause_arsenal_box = _vbox(arsenal_scroll, 5)
	pause_arsenal_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# Column 3: passive items from chests with xN counters and effects.
	var col3 := VBoxContainer.new()
	col3.add_theme_constant_override("separation", 6)
	col3.custom_minimum_size = Vector2(230, 0)
	col3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(col3)
	var c3_panel := _pause_card(col3)
	c3_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c3_panel.add_child(_section_title("ПАССИВНЫЕ ПРЕДМЕТЫ", Color("#c79bff")))
	var items_scroll := ScrollContainer.new()
	items_scroll.custom_minimum_size = Vector2(230, 190)
	items_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	items_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c3_panel.add_child(items_scroll)
	pause_items_box = _vbox(items_scroll, 6)
	pause_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	var resume_btn := Button.new()
	resume_btn.text = "ПРОДОЛЖИТЬ"
	resume_btn.custom_minimum_size = Vector2(250, 44)
	_apply_button_theme(resume_btn, C_GOLD, Color("#ffe08a"), Color("#fff3c4"), Color("#13213b"), title_font, 19, 14)
	resume_btn.pressed.connect(func() -> void: resume_requested.emit())
	buttons.add_child(resume_btn)
	var menu_btn := Button.new()
	menu_btn.text = "В МЕНЮ"
	menu_btn.custom_minimum_size = Vector2(190, 44)
	_apply_button_theme(menu_btn, Color(0.08, 0.2, 0.37, 1.0), Color(0.11, 0.27, 0.48, 1.0), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.6), C_WHITE, title_font, 17, 13)
	menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	buttons.add_child(menu_btn)
	var settings_btn := Button.new()
	settings_btn.text = "НАСТРОЙКИ"
	settings_btn.custom_minimum_size = Vector2(190, 44)
	_apply_button_theme(settings_btn, Color(0.08, 0.2, 0.37, 1.0), Color(0.11, 0.27, 0.48, 1.0), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.6), C_WHITE, title_font, 17, 13)
	settings_btn.pressed.connect(_open_settings)
	buttons.add_child(settings_btn)
	var ach_btn := Button.new()
	ach_btn.text = "ДОСТИЖЕНИЯ"
	ach_btn.custom_minimum_size = Vector2(210, 44)
	_apply_button_theme(ach_btn, Color(0.08, 0.2, 0.37, 1.0), Color(0.11, 0.27, 0.48, 1.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.6), C_WHITE, title_font, 17, 13)
	ach_btn.pressed.connect(_open_achievements)
	buttons.add_child(ach_btn)

	var pause_hint := _label("WASD — движение • Shift — бег • Space — прыжок • F — перекат • Ctrl — скатиться • E — взаимодействие\nМышь — камера • Колесо — зум • F10 — скрыть HUD • P/Esc — пауза • R — перезапуск", body_font, 12, Color(0.8, 0.9, 1.0, 0.65))
	pause_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(pause_hint)


func _pause_card(parent: Node) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.055, 0.13, 0.25, 0.92), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.26), 14, 1, 12, false))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	return _vbox(panel, 5)


func _pause_line(parent: Node, caption: String, value: String, value_color: Color = C_WHITE) -> void:
	var row := _hbox(parent, 6)
	var cap := _label(caption, body_font, 13, C_MUTED)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.clip_text = true
	row.add_child(cap)
	row.add_child(_label(value, bold_font, 13, value_color))


## Fills every pause-menu block with live run information.
func _fill_pause_info() -> void:
	if main == null or main.player == null or pause_weapon_box == null:
		return
	var player = main.player
	for box in [pause_weapon_box, pause_hero_box, pause_arsenal_box, pause_items_box]:
		if box != null:
			_clear_box(box)

	var base_wid := String(player.hero_base_weapon)
	var base_def: Dictionary = GameConfig.weapon_def(base_wid)
	if base_def.is_empty():
		base_wid = "fish_launcher"
		base_def = GameConfig.find_weapon("fish_launcher")
	if pause_weapon_title != null:
		pause_weapon_title.text = "ОРУЖИЕ • %s" % String(base_def.get("title", "")).to_upper()
	_pause_line(pause_weapon_box, "Урон", "%.1f" % player.get_current_damage())
	_pause_line(pause_weapon_box, "Скорострельность", "%.2f выстр/с" % player.get_current_fire_rate())
	if base_wid == "fish_launcher":
		_pause_line(pause_weapon_box, "Снаряды", "%d %s" % [1 + player.extra_projectiles, _plural_shots(1 + player.extra_projectiles)])
		_pause_line(pause_weapon_box, "Скорость снаряда", "%.1f м/с" % (GameConfig.PROJECTILE_SPEED * player.projectile_speed_mult))
		_pause_line(pause_weapon_box, "Пробитие", "%d  (+%d%% шанс)" % [player.pierce, int(round(player.pierce_chance * 100.0))])
		_pause_line(pause_weapon_box, "Дальность", "%.1f м" % (GameConfig.WEAPON_RANGE * player.weapon_range_mult))
		_pause_line(pause_weapon_box, "Бонус урона Рыбомёта", "+%d%%" % int(round((player.fish_damage_mult - 1.0) * 100.0)))
	else:
		_pause_line(pause_weapon_box, "Урон способностей", "+%d%%" % int(round(player.ability_damage * 100.0)))
		_pause_line(pause_weapon_box, "Скорость способностей", "+%d%%" % int(round(player.ability_rate * 100.0)))
		_pause_line(pause_weapon_box, "Урон всего оружия", "×%.2f" % player.total_damage_mult())
	_pause_line(pause_weapon_box, "Радиус подбора", "%.1f м" % player.pickup_radius)
	_pause_line(pause_weapon_box, "Крит", "%d%%  (×%.2f)" % [int(round(player.crit_chance * 100.0)), GameConfig.CRIT_MULTIPLIER + player.crit_mult_bonus])
	var active_ids: Array = []
	if base_wid == "fish_launcher":
		active_ids.append("fish_launcher")
	if main.weapons != null:
		for wid in main.weapons.owned:
			if not active_ids.has(String(wid)):
				active_ids.append(String(wid))
	var wnote := _label("Активных оружий: %d" % active_ids.size(), body_font, 12, Color(0.7, 0.83, 0.94, 0.85))
	wnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wnote.custom_minimum_size = Vector2(230, 0)
	pause_weapon_box.add_child(wnote)

	# Arsenal: only the weapons active in this run (not the whole list).
	if active_ids.is_empty():
		pause_arsenal_box.add_child(_label("Нет активного оружия", body_font, 13, C_MUTED))
	for wid in active_ids:
		var def: Dictionary = GameConfig.weapon_def(String(wid))
		if def.is_empty():
			continue
		var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
		var row := _hbox(pause_arsenal_box, 8)
		var icon := ItemIcon.new()
		row.add_child(icon)
		icon.setup(String(def.get("icon", "damage")), def.get("accent", C_GOLD), rarity["color"], 38.0, String(wid))
		var text_box := _vbox(row, 0)
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tcol := C_WHITE if wid != base_wid else C_GOLD
		text_box.add_child(_label(String(def["title"]), bold_font, 14, tcol))
		var cds := "автоатака" if wid == base_wid and wid == "fish_launcher" else "КД %.1f с  •  урон %.0f" % [float(def.get("cooldown", 0.0)), float(def.get("damage", 0.0))]
		text_box.add_child(_label(cds, body_font, 11, Color(0.68, 0.82, 0.94, 0.85)))
		row.add_child(_label("ОСНОВНОЕ" if wid == base_wid else "АКТИВНО", title_font, 10, C_GOLD if wid == base_wid else C_GREEN))

	# Passive items: compact icon flow like the bottom tray.
	if player.item_counts.is_empty():
		var empty_lbl := _label("Пока нет предметов.\nОткрывай сундуки на арене — обычные и редкие.", body_font, 15, C_MUTED)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.custom_minimum_size = Vector2(240, 0)
		pause_items_box.add_child(empty_lbl)
	else:
		var flow := FlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		pause_items_box.add_child(flow)
		for item_id in GameConfig.ITEM_ORDER:
			if not player.item_counts.has(item_id):
				continue
			var def: Dictionary = GameConfig.find_item(String(item_id))
			var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
			var count := int(player.item_counts[item_id])
			var icon := ItemIcon.new()
			flow.add_child(icon)
			icon.setup(String(def.get("icon", "damage")), def.get("accent", rarity["color"]), rarity["color"], 38.0, String(item_id))
			icon.count = count
			icon.set_meta_text(String(def.get("title", item_id)), String(def.get("desc", "")), String(rarity["title"]))
			icon.hover_started.connect(_on_tray_icon_hover)
			icon.hover_ended.connect(_on_tray_icon_unhover)


# ===========================================================================
# Game over overlay
# ===========================================================================

func _build_gameover() -> void:
	gameover_overlay = Control.new()
	gameover_overlay.name = "GameOver"
	gameover_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(gameover_overlay)
	gameover_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gameover_overlay.visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.035, 0.08, 0.8)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	gameover_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameover_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	var title := _label("ИГРА ОКОНЧЕНА", title_font, 68, Color("#ff7084"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(title, Color(0.06, 0.02, 0.08, 0.96), 10, Color(0.0, 0.02, 0.08, 0.55), 6)
	column.add_child(title)
	var sub := _label("Пингвин сражался до последнего пера", body_font, 22, C_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	gameover_title_label = title
	gameover_sub_label = sub
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	column.add_child(gap)

	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 18)
	stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(stats_row)

	var time_stat := _stat_card("ВРЕМЯ ВЫЖИВАНИЯ", C_CYAN)
	gameover_time_value = time_stat[1]
	stats_row.add_child(time_stat[0])
	var level_stat := _stat_card("УРОВЕНЬ", C_GOLD)
	gameover_level_value = level_stat[1]
	stats_row.add_child(level_stat[0])
	var kills_stat := _stat_card("УБИТО МОБОВ", Color("#ff9a8a"))
	gameover_kills_value = kills_stat[1]
	stats_row.add_child(kills_stat[0])

	gameover_extra_label = _label("", bold_font, 17, C_MUTED)
	gameover_extra_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(gameover_extra_label)

	gameover_record_label = _label("", bold_font, 18, C_CYAN)
	gameover_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gameover_record_label.visible = false
	column.add_child(gameover_record_label)

	gameover_reward_label = _label("", title_font, 23, C_GOLD)
	gameover_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gameover_reward_label.visible = false
	column.add_child(gameover_reward_label)

	gameover_ach_label = _label("", bold_font, 15, Color("#ffd166"))
	gameover_ach_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gameover_ach_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gameover_ach_label.custom_minimum_size = Vector2(720, 0)
	gameover_ach_label.visible = false
	column.add_child(gameover_ach_label)

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 12)
	column.add_child(gap2)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(buttons)
	var restart_btn := Button.new()
	restart_btn.text = "ИГРАТЬ СНОВА"
	restart_btn.custom_minimum_size = Vector2(300, 66)
	_apply_button_theme(restart_btn, C_GOLD, Color("#ffe08a"), Color("#fff3c4"), Color("#13213b"), title_font, 27, 19)
	restart_btn.pressed.connect(func() -> void: restart_requested.emit())
	buttons.add_child(restart_btn)
	var menu_btn := Button.new()
	menu_btn.text = "В МЕНЮ"
	menu_btn.custom_minimum_size = Vector2(220, 66)
	_apply_button_theme(menu_btn, Color(0.08, 0.2, 0.37, 1.0), Color(0.11, 0.27, 0.48, 1.0), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.6), C_WHITE, title_font, 24, 19)
	menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	buttons.add_child(menu_btn)

	var hint := _label("Enter / R — начать заново   •   Esc — в меню", body_font, 16, Color(0.8, 0.9, 1.0, 0.68))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)


func _stat_card(caption: String, accent: Color) -> Array:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(270, 128)
	panel.add_theme_stylebox_override("panel", _style(Color(0.055, 0.13, 0.25, 0.97), Color(accent.r, accent.g, accent.b, 0.55), 20, 2, 14))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := _vbox(panel, 2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var value_lbl := _label("0", title_font, 36, C_WHITE)
	value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(value_lbl)
	var cap := _label(caption, bold_font, 15, accent)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(cap)
	return [panel, value_lbl]


func show_game_over(stats: Dictionary) -> void:
	levelup_overlay.visible = false
	pause_overlay.visible = false
	chest_overlay.visible = false
	menu_overlay.visible = false
	_hide_meta_overlays()
	hide_toast()
	gameover_overlay.visible = true
	hud_root.visible = true
	gameover_time_value.text = GameConfig.format_timer(float(stats.get("survival_time", 0.0)))
	gameover_level_value.text = str(int(stats.get("level", 1)))
	gameover_kills_value.text = str(int(stats.get("kills", 0)))
	var victory := bool(stats.get("victory", false))
	var reason := String(stats.get("victory_reason", ""))
	if victory:
		gameover_title_label.text = "ПОБЕДА!"
		gameover_title_label.add_theme_color_override("font_color", C_GOLD)
		if reason == "died_in_final_wave":
			gameover_sub_label.text = "Колосс повержен! Пингвин пал в финальной волне — забег засчитан."
			gameover_sub_label.add_theme_color_override("font_color", Color("#ffb347"))
		else:
			gameover_sub_label.text = "Ледяной колосс повержен, пингвин ушёл через золотой портал!"
			gameover_sub_label.add_theme_color_override("font_color", Color("#ffe7a0"))
	else:
		gameover_title_label.text = "ИГРА ОКОНЧЕНА"
		gameover_title_label.add_theme_color_override("font_color", Color("#ff7084"))
		gameover_sub_label.text = "Пингвин сражался до последнего пера"
		gameover_sub_label.add_theme_color_override("font_color", C_MUTED)
	var phase2_time := float(stats.get("phase2_time", 0.0))
	var map_lvl := int(stats.get("map_level", 1))
	# Total kills of the whole run: every level counts, even when the run was lost.
	var kill_line := "Убито мобов за забег: %d (со всех уровней)" % int(stats.get("kills", 0))
	if phase2_time > 0.0 or map_lvl > 1:
		gameover_extra_label.text = "%s  •  локация %d / %d  •  во второй фазе: %s  •  сила врагов: %d%%  •  оружий: %d" % [
			kill_line, map_lvl, GameConfig.LEVEL_COUNT, GameConfig.format_timer(phase2_time), int(round(float(stats.get("enemy_scale", 1.0)) * 100.0)), int(stats.get("weapons_owned", 1))
		]
	else:
		gameover_extra_label.text = kill_line + "  •  первая фаза пройдена не до конца"

	var survival := float(stats.get("survival_time", 0.0))
	var best := float(stats.get("best_time", survival))
	var new_record := bool(stats.get("new_record", false))
	gameover_record_label.visible = true
	gameover_record_label.text = "Рекорд: %s%s" % [GameConfig.format_timer(best), "   •   НОВЫЙ РЕКОРД!" if new_record else ""]
	gameover_record_label.add_theme_color_override("font_color", C_GOLD if new_record else C_CYAN)

	var earned := int(stats.get("fish_earned", 0))
	var meta = get_node_or_null("/root/Meta")
	var total_fish := int(stats.get("fish_total", meta.fish if meta != null else earned))
	gameover_reward_label.visible = true
	var penalty := clampf(float(stats.get("fish_penalty", 0.0)), 0.0, 1.0)
	if penalty > 0.0:
		gameover_reward_label.text = "РЫБКИ: +%d (штраф −%d%%)   •   ВСЕГО: %d" % [earned, int(round(penalty * 100.0)), total_fish]
	else:
		gameover_reward_label.text = "РЫБКИ: +%d   •   ВСЕГО: %d" % [earned, total_fish]

	var unlocked: Array = stats.get("achievements", [])
	gameover_ach_label.visible = not unlocked.is_empty()
	if not unlocked.is_empty():
		gameover_ach_label.text = "Достижения: %s" % " • ".join(unlocked)


# ===========================================================================
# Visibility helpers
# ===========================================================================

func show_menu() -> void:
	menu_overlay.visible = true
	hud_root.visible = false
	levelup_overlay.visible = false
	pause_overlay.visible = false
	gameover_overlay.visible = false
	chest_overlay.visible = false
	if merchant_overlay != null:
		merchant_overlay.visible = false
	set_interact_prompt("")
	_hide_meta_overlays()
	hide_toast()
	refresh_menu_meta()
	phase2_active = false
	vignette_flash = 0.0
	if vignette_material:
		vignette_material.set_shader_parameter("strength", 0.0)
	flash_rect.modulate = Color(1, 1, 1, 0)
	if pulse_rect:
		pulse_rect.modulate = Color(1, 1, 1, 0)


func show_game_hud() -> void:
	menu_overlay.visible = false
	hud_root.visible = true
	levelup_overlay.visible = false
	pause_overlay.visible = false
	gameover_overlay.visible = false
	_hide_meta_overlays()
	hide_toast()
	clear_tray()
	chest_overlay.visible = false
	if merchant_overlay != null:
		merchant_overlay.visible = false
	set_interact_prompt("")


func show_pause() -> void:
	_fill_pause_info()
	_fill_stats_dock()
	pause_overlay.visible = true
	levelup_overlay.visible = false
	chest_overlay.visible = false


func hide_pause() -> void:
	pause_overlay.visible = false
	_hide_meta_overlays()


func hide_levelup() -> void:
	levelup_overlay.visible = false


func hide_game_over() -> void:
	gameover_overlay.visible = false


# ===========================================================================
# Passive item tray, tooltips, item badge
# ===========================================================================

func reset_run() -> void:
	achievement_toast_queue.clear()
	achievement_toast_active = false
	achievement_toast_timer = 0.0
	if achievement_toast_panel != null:
		achievement_toast_panel.visible = false
	clear_tray()
	var meta = get_node_or_null("/root/Meta")
	if hero_name_panel_label != null and meta != null and meta.has_method("get_selected_hero"):
		var hero: Dictionary = GameConfig.HEROES.get(String(meta.get_selected_hero()), {})
		hero_name_panel_label.text = String(hero.get("title", "ПИНГВИН")).to_upper()
	refresh_weapon_badge()


## Top-left weapon badge: shows the active hero's base weapon, not always
## the penguin fish launcher.
func refresh_weapon_badge() -> void:
	if weapon_badge == null:
		return
	var meta = get_node_or_null("/root/Meta")
	var hero_id := "penguin"
	if meta != null and meta.has_method("get_selected_hero"):
		hero_id = String(meta.get_selected_hero())
	var hero: Dictionary = GameConfig.HEROES.get(hero_id, {})
	var base_wid := String(hero.get("base_weapon", "fish_launcher"))
	var def: Dictionary = GameConfig.weapon_def(base_wid)
	if def.is_empty():
		def = GameConfig.find_weapon("fish_launcher")
	var accent: Color = def.get("accent", Color("#ffd166"))
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	weapon_badge.set_data(String(def.get("icon", "fish")), accent, rarity["color"], 0, base_wid)
	weapon_badge.set_meta_text(String(def.get("title", "Рыбомёт")), String(def.get("desc", "")), "ОРУЖИЕ")
	if weapon_badge_name != null:
		weapon_badge_name.text = String(def.get("title", "Рыбомёт")).to_upper()
	if weapon_badge_sub != null:
		var count := 1
		if main != null and main.weapons != null:
			count = main.weapons.owned.size() + (1 if base_wid == "fish_launcher" else 0)
		weapon_badge_sub.text = "Оружий: %d  •  автоатака" % maxi(1, count)


func clear_tray() -> void:
	if tray_row_a == null:
		return
	_tray_order.clear()
	for item_id in _tray_icons:
		var icon = _tray_icons[item_id]
		if icon != null and is_instance_valid(icon):
			if icon.get_parent() != null:
				icon.get_parent().remove_child(icon)
			icon.queue_free()
	_tray_icons.clear()
	tray_row_a.visible = false
	tray_row_b.visible = false
	tray_empty_label.visible = false
	if tray_panel != null:
		tray_panel.visible = false
	_hide_tooltip()
	if item_badge != null:
		if _item_badge_tween != null and _item_badge_tween.is_valid():
			_item_badge_tween.kill()
		item_badge.visible = false
		item_badge.scale = Vector2.ONE


## Places tray icons in rows of 12 (max 2 rows), centered. The tray is
## hidden while empty and grows with the number of collected items.
func _rebuild_tray() -> void:
	if tray_row_a == null:
		return
	for i in _tray_order.size():
		var icon = _tray_icons.get(_tray_order[i])
		if icon == null or not is_instance_valid(icon):
			continue
		var row_idx: int = i / 12
		var row: HBoxContainer = tray_row_a
		if row_idx == 1:
			row = tray_row_b
		elif row_idx == 2:
			row = tray_row_c
		elif row_idx >= 3:
			row = tray_row_d
		if icon.get_parent() != row:
			if icon.get_parent() != null:
				icon.get_parent().remove_child(icon)
			row.add_child(icon)
	var count := _tray_order.size()
	tray_row_a.visible = count > 0
	tray_row_b.visible = count > 12
	tray_row_c.visible = count > 24
	tray_row_d.visible = count > 36
	tray_empty_label.visible = false
	if tray_panel != null:
		tray_panel.visible = count > 0
		if count > 0:
			var cols: int = mini(count, 12)
			var width: float = clampf(34.0 + float(cols) * 43.0, 96.0, 540.0)
			var rows_n: int = (count - 1) / 12 + 1
			var height: float = 12.0 + float(rows_n) * 42.0
			tray_panel.offset_left = -width * 0.5
			tray_panel.offset_right = width * 0.5
			tray_panel.offset_top = -12.0 - height
			tray_panel.offset_bottom = -12.0


## Adds a passive item chest reward to the bottom tray. A repeated item bumps
## the xN counter on the existing icon.
func add_item_to_tray(item_id: String, icon_kind: String, accent: Color, rarity_color: Color) -> void:
	if tray_row_a == null:
		return
	if _tray_icons.has(item_id):
		var existing: ItemIcon = _tray_icons[item_id]
		existing.increment()
		if item_tooltip.visible and tooltip_title.text == existing.title:
			_on_tray_icon_hover(existing)
		_update_item_badge(existing)
		return
	var def: Dictionary = GameConfig.find_item(item_id)
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	var icon := ItemIcon.new()
	tray_row_a.add_child(icon)
	icon.setup(icon_kind, accent, rarity_color, 38.0, item_id)
	icon.set_meta_text(String(def.get("title", item_id)), String(def.get("desc", "")), String(rarity["title"]))
	icon.hover_started.connect(_on_tray_icon_hover)
	icon.hover_ended.connect(_on_tray_icon_unhover)
	_tray_icons[item_id] = icon
	_tray_order.append(item_id)
	_rebuild_tray()
	_update_item_badge(icon)


## Removes one copy of an item from the tray (microwave exchange).
func remove_item_from_tray(item_id: String) -> void:
	if not _tray_icons.has(item_id):
		return
	var icon = _tray_icons[item_id]
	if icon == null or not is_instance_valid(icon):
		_tray_icons.erase(item_id)
		_tray_order.erase(item_id)
		_rebuild_tray()
		return
	if icon.count > 1:
		icon.count -= 1
		icon.queue_redraw()
		if item_tooltip.visible and tooltip_title.text == icon.title:
			_on_tray_icon_hover(icon)
		_update_item_badge(icon)
		return
	_tray_icons.erase(item_id)
	_tray_order.erase(item_id)
	if icon.get_parent() != null:
		icon.get_parent().remove_child(icon)
	icon.queue_free()
	_rebuild_tray()
	_hide_tooltip()


## Mirrors the newest tray item in the compact badge under the HP bar.
func _update_item_badge(_icon: ItemIcon) -> void:
	if item_badge != null:
		item_badge.visible = false


func _on_tray_icon_hover(icon: ItemIcon) -> void:
	if item_tooltip == null:
		return
	tooltip_title.text = icon.title
	tooltip_title.add_theme_color_override("font_color", icon.rarity_color.lightened(0.35))
	var meta_text := icon.rarity_title
	if icon.count > 1:
		meta_text += "  •  x%d" % icon.count
	tooltip_meta.text = meta_text
	tooltip_meta.add_theme_color_override("font_color", icon.rarity_color)
	tooltip_desc.text = icon.desc
	item_tooltip.add_theme_stylebox_override("panel", _style(Color(0.035, 0.09, 0.19, 0.97), Color(icon.rarity_color.r, icon.rarity_color.g, icon.rarity_color.b, 0.85), 14, 2, 10, true))
	item_tooltip.visible = true
	item_tooltip.reset_size()
	var icon_rect := icon.get_global_rect()
	var vp := get_viewport().get_visible_rect().size
	var tt_size := item_tooltip.get_combined_minimum_size()
	var pos := Vector2(icon_rect.position.x + icon_rect.size.x * 0.5 - tt_size.x * 0.5, icon_rect.position.y - tt_size.y - 10.0)
	pos.x = clampf(pos.x, 12.0, maxf(12.0, vp.x - tt_size.x - 12.0))
	pos.y = clampf(pos.y, 12.0, maxf(12.0, vp.y - tt_size.y - 12.0))
	item_tooltip.position = pos


func _on_tray_icon_unhover(_icon: ItemIcon) -> void:
	_hide_tooltip()


func _hide_tooltip() -> void:
	if item_tooltip != null:
		item_tooltip.visible = false



# ===========================================================================
# Per-frame HUD update
# ===========================================================================

func _process(delta: float) -> void:
	phase2_pulse += delta
	_update_achievement_toast(delta)
	_update_penguin_comment(delta)
	update_effects(delta)
	if heroes_overlay != null and heroes_overlay.visible and _hero_model_holder != null and is_instance_valid(_hero_model_holder) and not _hero_dragging:
		_hero_preview_yaw += delta * 0.45
		_hero_model_holder.rotation.y = _hero_preview_yaw
	if main == null:
		return
	if stats_dock != null:
		var want_dock: bool = main.is_paused_screen() and pause_overlay != null and pause_overlay.visible
		if want_dock and not stats_dock.visible:
			_fill_stats_dock()
		stats_dock.visible = want_dock
	if hud_root.visible and main.player != null:
		# Text-heavy HUD refresh at 20 Hz instead of every rendered frame.
		_hud_refresh_accum += delta
		if _hud_refresh_accum >= 0.05:
			_hud_refresh_accum = 0.0
			_refresh_hud()

	# Tab held: show full-screen minimap.
	if full_minimap != null and is_instance_valid(full_minimap):
		full_minimap.visible = Input.is_key_pressed(KEY_TAB)

	# Restart progress indicator: shown when R is held in game.
	if restart_progress_circle != null and is_instance_valid(restart_progress_circle):
		restart_progress_circle.visible = main.r_hold_timer > 0.0 and main.state == 1
		if restart_progress_circle.visible:
			var pct := clampf(main.r_hold_timer / 5.0, 0.0, 1.0)
			restart_progress_circle.text = "Перезапуск: %d%%" % int(pct * 100.0)


func update_effects(delta: float) -> void:
	vignette_flash = maxf(0.0, vignette_flash - delta * 1.9)
	var low_hp := 0.0
	if main != null and main.player != null and not main.player.is_dead:
		var frac: float = main.player.hp / maxf(1.0, main.player.max_hp)
		if frac < 0.32:
			low_hp = (0.32 - frac) / 0.32 * (0.42 + 0.12 * sin(phase2_pulse * 6.0))
	var strength := clampf(vignette_flash + maxf(0.0, low_hp), 0.0, 1.0)

	# Phase 2: the red vignette grows with elapsed time, and a faint full-screen
	# pulse beats in time with the timer.
	var pulse_alpha := 0.0
	if phase2_active and main != null and main.phase >= 2:
		var pulse := 0.5 + 0.5 * sin(phase2_pulse * 6.8)
		var grown := 0.09 + clampf(float(main.phase2_elapsed) / 90.0, 0.0, 1.0) * 0.72
		strength = maxf(strength, grown + 0.035 * pulse)
		pulse_alpha = 0.018 + 0.030 * pulse
	if vignette_material:
		vignette_material.set_shader_parameter("strength", clampf(strength, 0.0, 1.0))
	if pulse_rect:
		pulse_rect.modulate = Color(1, 1, 1, pulse_alpha)


func _refresh_hud() -> void:
	var player = main.player
	if player == null:
		return
	var hp_frac: float = clampf(player.hp / maxf(1.0, player.max_hp), 0.0, 1.0)
	hp_bar.max_value = player.max_hp
	hp_bar.value = player.hp
	var hp_color := C_GREEN
	if hp_frac <= 0.25:
		hp_color = C_RED
	elif hp_frac <= 0.5:
		hp_color = C_GOLD
	hp_fill_style.bg_color = hp_color
	hp_label.text = "%d / %d HP" % [int(ceil(player.hp)), int(round(player.max_hp))]
	var has_shield: bool = player.shield_max > 0.0
	shield_wrap.visible = has_shield
	if has_shield:
		shield_bar.max_value = player.shield_max
		shield_bar.value = player.shield
		shield_fill_style.bg_color = C_CYAN if player.shield > 0.0 else C_MUTED
		shield_label.text = "ЩИТ %d / %d" % [int(ceil(player.shield)), int(ceil(player.shield_max))]

	var xp_need: int = GameConfig.xp_needed(player.level)
	xp_bar.max_value = float(xp_need)
	xp_bar.value = float(player.xp)
	xp_label.text = "ОПЫТ  %d / %d" % [player.xp, xp_need]
	level_label.text = "УР. %d" % player.level

	# Status effects under the XP bar.
	var status_parts: Array = []
	if player.slow_timer > 0.0:
		status_parts.append("ЗАМЕДЛЕНИЕ %.1fс" % player.slow_timer)
	if player.poison_time > 0.0:
		status_parts.append("ЯД %.1fс" % player.poison_time)
	if main.surge_timer > 0.0:
		status_parts.append("НАПЛЫВ ×2 %.0fс" % ceil(main.surge_timer))
	var altar_alive: int = main.altar_pack_alive()
	if altar_alive > 0:
		status_parts.append("АЛТАРЬ: осталось %d" % altar_alive)
	if String(main.weather_kind) == "blizzard":
		status_parts.append("МЕТЕЛЬ %.0fс" % ceil(main.weather_timer))
	elif String(main.weather_kind) == "clear_frost":
		status_parts.append("ЯСНЫЙ МОРОЗ %.0fс" % ceil(main.weather_timer))
	if float(player.curse_timer) > 0.0:
		status_parts.append("ПРОКЛЯТИЕ −20%% УРОНА %.0fс" % ceil(player.curse_timer))
	status_label.visible = not status_parts.is_empty()
	if not status_parts.is_empty():
		status_label.text = "  •  ".join(status_parts)
		var status_color := C_CYAN if player.poison_time <= 0.0 else (C_GREEN if player.slow_timer <= 0.0 else C_GOLD)
		status_label.add_theme_color_override("font_color", status_color)

	if coins_value != null:
		coins_value.text = str(main.coins)
	_update_boss_bar()

	# Stamina bar under the HP / XP bars.
	stamina_bar.max_value = player.max_stamina
	stamina_bar.value = player.stamina
	var st_frac: float = clampf(player.stamina / maxf(1.0, player.max_stamina), 0.0, 1.0)
	stamina_fill_style.bg_color = C_GOLD if st_frac > 0.3 else C_RED
	stamina_label.text = "СТАМИНА %d" % int(round(player.stamina))

	# Compact weapon badge: latest weapon icon + total weapon count.
	var total_weapons: int = 1 + (main.weapons.owned.size() if main.weapons != null else 0)
	var badge_weapon := "fish_launcher"
	if main.weapons != null and not main.weapons.owned.is_empty():
		badge_weapon = main.weapons.owned[main.weapons.owned.size() - 1]
	var badge_def: Dictionary = GameConfig.find_weapon(badge_weapon)
	var badge_rarity: Dictionary = GameConfig.rarity_info(String(badge_def.get("rarity", "common")))
	var badge_accent: Color = badge_def.get("accent", C_GOLD)
	weapon_badge.set_data(String(badge_def.get("icon", "fish")), badge_accent, badge_rarity["color"], total_weapons, badge_weapon)
	weapon_badge.set_meta_text(String(badge_def.get("title", "Рыбомёт")), String(badge_def.get("desc", "")), "ОРУЖИЕ • " + String(badge_rarity["title"]))
	weapon_badge_name.text = String(badge_def.get("title", "Рыбомёт")).to_upper()
	weapon_badge_name.add_theme_color_override("font_color", badge_accent)
	weapon_badge_sub.text = "Оружий: %d  •  автоатака" % total_weapons

	# Equipment slot: icon, name and level under the weapon badge.
	if equipment_badge != null:
		var eq_id := String(player.equipment_id)
		if eq_id == "":
			equipment_badge.visible = false
			equipment_badge_name.text = "СНАРЯЖЕНИЕ"
			equipment_badge_name.add_theme_color_override("font_color", C_MUTED)
			equipment_badge_sub.text = "Снаряжение: нет — бери на новом уровне"
			equipment_badge_sub.add_theme_color_override("font_color", C_MUTED)
			_equip_visual_key = ""
		else:
			var eq_key := "%s_%d" % [eq_id, int(player.equipment_level)]
			if eq_key != _equip_visual_key:
				_equip_visual_key = eq_key
				var eq_def: Dictionary = GameConfig.find_equipment(eq_id)
				var eq_rarity: Dictionary = GameConfig.rarity_info(String(eq_def.get("rarity", "common")))
				var eq_accent: Color = eq_def.get("accent", C_CYAN)
				equipment_badge.visible = true
				equipment_badge.set_data(String(eq_def.get("icon", "max_hp")), eq_accent, eq_rarity["color"], maxi(1, int(player.equipment_level)), eq_id)
				equipment_badge.set_meta_text(String(eq_def.get("title", "")), "Ур. %d: %s" % [player.equipment_level, String(eq_def.get("desc", ""))], "СНАРЯЖЕНИЕ  •  " + String(eq_rarity["title"]))
				equipment_badge_name.text = String(eq_def.get("title", "")).to_upper()
				equipment_badge_name.add_theme_color_override("font_color", eq_accent)
				equipment_badge_sub.text = "Снаряжение: 1  •  ур. %d" % player.equipment_level
				equipment_badge_sub.add_theme_color_override("font_color", C_MUTED)

	# Timer and phase block.
	var is_phase_two: bool = main.phase >= 2
	var map_level := int(main.level)
	var lvl_prefix := "" if map_level <= 1 else "УР. %d  •  " % map_level
	var pulse: float = 0.5 + 0.5 * sin(phase2_pulse * 6.8)
	if not is_phase_two and map_level >= GameConfig.LEVEL_COUNT:
		phase_label.text = "БОСС  •  ЛЕДЯНОЙ КОЛОСС"
		phase_label.add_theme_color_override("font_color", Color("#ffb347").lerp(Color("#ffe0a8"), pulse * 0.4))
		timer_label.text = "1 НА КАРТЕ"
		timer_label.add_theme_color_override("font_color", Color("#ffd9a0"))
		scale_label.text = "ЛОГОВО КОЛОССА  •  УРОВЕНЬ %d / %d" % [map_level, GameConfig.LEVEL_COUNT]
		scale_label.add_theme_color_override("font_color", C_MUTED)
		timer_panel_style.border_color = Color("#ff8a3d").lerp(Color("#ffd166"), pulse * 0.5)
		timer_panel.queue_redraw()
	elif not is_phase_two:
		phase_label.text = lvl_prefix + "ФАЗА 1  •  ДО ПЕРЕГРУЗКИ"
		phase_label.add_theme_color_override("font_color", C_CYAN)
		timer_label.text = GameConfig.format_timer(ceil(main.phase1_time_remaining) if main.phase1_time_remaining > 0.001 else 0.0)
		timer_label.add_theme_color_override("font_color", C_WHITE)
		scale_label.text = "СИЛА ВРАГОВ: 100%"
		scale_label.add_theme_color_override("font_color", C_MUTED)
		timer_panel_style.border_color = Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.42)
	elif main.final_wave_active:
		phase_label.text = "ФИНАЛЬНАЯ ВОЛНА  •  x3"
		phase_label.add_theme_color_override("font_color", C_GOLD.lerp(Color("#fff3c4"), pulse * 0.6))
		timer_label.text = GameConfig.format_timer(floor(main.phase2_elapsed + 0.0001))
		timer_label.add_theme_color_override("font_color", Color("#ffe7a0").lerp(C_GOLD, pulse))
		scale_label.text = "СИЛА ВРАГОВ: %d%%  •  РЫБКИ x3" % int(round(float(main.enemy_scale) * 100.0))
		scale_label.add_theme_color_override("font_color", Color("#ffe7a0"))
		timer_panel_style.border_color = C_GOLD.lerp(Color("#fff3c4"), pulse * 0.5)
		timer_panel.queue_redraw()
	else:
		phase_label.text = lvl_prefix + "ФАЗА 2  •  ПЕРЕГРУЗКА"
		phase_label.add_theme_color_override("font_color", C_RED.lerp(Color("#ffc4c9"), pulse * 0.65))
		timer_label.text = GameConfig.format_timer(floor(main.phase2_elapsed + 0.0001))
		timer_label.add_theme_color_override("font_color", Color("#ff8b97").lerp(Color("#ff2f45"), pulse))
		var cur_scale: float = main.enemy_scale
		scale_label.text = "СИЛА ВРАГОВ: %d%%" % int(round(cur_scale * 100.0))
		scale_label.add_theme_color_override("font_color", Color("#ffd0d5").lerp(C_RED, pulse * 0.5))
		timer_panel_style.border_color = Color("#ff4d60").lerp(Color("#ffc0c6"), pulse * 0.55)
		# keep the panel style resource alive and refresh its drawing
		timer_panel.queue_redraw()


## Health bar for the final boss and for any alive miniboss.
func _update_boss_bar() -> void:
	if boss_panel == null:
		return
	var boss = null
	if main.boss_enemy != null and is_instance_valid(main.boss_enemy) and main.boss_enemy.alive:
		boss = main.boss_enemy
	else:
		# Prefer the level's main boss over minibosses; otherwise use the most hurt one.
		var best_ratio := 2.0
		for e in main.enemies:
			if e == null or not is_instance_valid(e) or not e.alive or not e.is_boss:
				continue
			if String(e.kind) == GameConfig.BOSS_KIND:
				boss = e
				break
			if float(e.hp_ratio) < best_ratio:
				best_ratio = float(e.hp_ratio)
				boss = e
	if boss == null:
		boss_panel.visible = false
		return
	var bdef: Dictionary = GameConfig.ENEMIES.get(String(boss.kind), {})
	boss_name_label.text = String(bdef.get("title", "БОСС")).to_upper()
	boss_hp_bar.max_value = maxf(1.0, float(boss._max_hp_now()))
	boss_hp_bar.value = maxf(0.0, float(boss.hp))
	boss_panel.visible = true


func _plural_shots(n: int) -> String:
	if n % 10 == 1 and n % 100 != 11:
		return "снаряд"
	if n % 10 in [2, 3, 4] and not (n % 100 in [12, 13, 14]):
		return "снаряда"
	return "снарядов"


# ===========================================================================
# Keyboard shortcuts (work while paused)
# ===========================================================================

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	var code: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode

	# F10: toggle HUD visibility during a run (no pause).
	if code == KEY_F10 and main != null and main.state == 1:
		root.visible = not root.visible
		get_viewport().set_input_as_handled()
		return


	if _any_meta_overlay_visible():
		if code == KEY_ESCAPE:
			_close_meta_overlays()
			get_viewport().set_input_as_handled()
			return

	if merchant_overlay != null and merchant_overlay.visible:
		if code == KEY_ESCAPE:
			merchant_closed.emit()
		elif not microwave_mode and (code == KEY_1 or code == KEY_KP_1):
			_accept_merchant_key(0)
		elif not microwave_mode and (code == KEY_2 or code == KEY_KP_2):
			_accept_merchant_key(1)
		elif not microwave_mode and (code == KEY_3 or code == KEY_KP_3):
			_accept_merchant_key(2)
		else:
			# In the microwave only mouse clicks choose an item; keys do nothing.
			return
		get_viewport().set_input_as_handled()
		return

	if chest_overlay.visible:
		if code == KEY_1 or code == KEY_KP_1:
			_accept_chest_key(0)
		elif code == KEY_2 or code == KEY_KP_2:
			_accept_chest_key(1)
		elif code == KEY_3 or code == KEY_KP_3:
			_accept_chest_key(2)
		else:
			return
		get_viewport().set_input_as_handled()
		return

	if levelup_overlay.visible:
		if code == KEY_1 or code == KEY_KP_1:
			_accept_key_choice(0)
		elif code == KEY_2 or code == KEY_KP_2:
			_accept_key_choice(1)
		elif code == KEY_3 or code == KEY_KP_3:
			_accept_key_choice(2)
		else:
			return
		get_viewport().set_input_as_handled()
		return

	if pause_overlay.visible:
		if code == KEY_ESCAPE or code == KEY_P:
			resume_requested.emit()
			get_viewport().set_input_as_handled()
		elif code == KEY_R and not _any_meta_overlay_visible():
			restart_requested.emit()
			get_viewport().set_input_as_handled()
		return

	if gameover_overlay.visible:
		if code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE or code == KEY_R:
			restart_requested.emit()
			get_viewport().set_input_as_handled()
		elif code == KEY_ESCAPE:
			menu_requested.emit()
			get_viewport().set_input_as_handled()
		return

	if menu_overlay.visible:
		if code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE:
			start_requested.emit()
			get_viewport().set_input_as_handled()
		return

	if main != null and main.can_pause():
		if code == KEY_ESCAPE or code == KEY_P:
			pause_requested.emit()
			get_viewport().set_input_as_handled()


func _accept_key_choice(index: int) -> void:
	if index < 0 or index >= upgrade_choices.size():
		return
	_on_upgrade_pressed(index)


func _accept_chest_key(index: int) -> void:
	if index < 0 or index >= chest_choice_options.size():
		return
	_on_chest_card_pressed(index)


func _accept_merchant_key(index: int) -> void:
	if microwave_mode:
		return
	if index < 0 or index >= merchant_buttons.size():
		return
	_on_merchant_card_pressed(index)


# ===========================================================================
# Toast messages (chest rewards, new weapons, minibosses, achievements)
# ===========================================================================

func _build_achievement_toast() -> void:
	achievement_toast_panel = PanelContainer.new()
	achievement_toast_panel.name = "AchievementToast"
	achievement_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	achievement_toast_panel.visible = false
	achievement_toast_panel.anchor_left = 0.5
	achievement_toast_panel.anchor_right = 0.5
	achievement_toast_panel.anchor_top = 0.0
	achievement_toast_panel.anchor_bottom = 0.0
	achievement_toast_panel.offset_left = -310
	achievement_toast_panel.offset_right = 310
	achievement_toast_panel.offset_top = 86
	achievement_toast_panel.offset_bottom = 146
	achievement_toast_panel.add_theme_stylebox_override("panel", _style(Color(0.06, 0.12, 0.23, 0.88), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.65), 14, 2, 8, true))
	root.add_child(achievement_toast_panel)
	var box := _vbox(achievement_toast_panel, 1)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	achievement_toast_label = _label("", title_font, 16, C_GOLD)
	achievement_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	achievement_toast_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(achievement_toast_label)
	achievement_toast_reward = _label("", body_font, 12, C_MUTED)
	achievement_toast_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(achievement_toast_reward)


## Adds an achievement notification to the queue (2.5 s each, one by one).
func queue_achievement_toast(title_text: String, reward: int = 30) -> void:
	achievement_toast_queue.append({"title": title_text, "reward": reward})
	if not achievement_toast_active:
		_show_next_achievement_toast()


## True while a menu, pause, pause-like choice screen or the full map is open:
## pop-up achievement banners wait so they never cover headers or buttons.
func _toast_blocked_by_overlay() -> bool:
	for ov in [menu_overlay, pause_overlay, levelup_overlay, chest_overlay, gameover_overlay, merchant_overlay, full_minimap]:
		if ov != null and ov.visible:
			return true
	return _any_meta_overlay_visible()


## Hides an active achievement banner and puts it back at the front of the
## queue so it appears again after the overlay closes.
func _suspend_achievement_toast() -> void:
	if achievement_toast_active and not _achievement_toast_current.is_empty():
		achievement_toast_queue.push_front(_achievement_toast_current.duplicate())
	achievement_toast_active = false
	achievement_toast_timer = 0.0
	_achievement_toast_current = {}
	if achievement_toast_panel != null:
		achievement_toast_panel.visible = false


func _build_penguin_comment() -> void:
	penguin_comment_panel = PanelContainer.new()
	penguin_comment_panel.name = "PenguinComment"
	penguin_comment_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	penguin_comment_panel.visible = false
	penguin_comment_panel.anchor_left = 0.5
	penguin_comment_panel.anchor_right = 0.5
	penguin_comment_panel.anchor_top = 0.0
	penguin_comment_panel.anchor_bottom = 0.0
	penguin_comment_panel.offset_left = -150
	penguin_comment_panel.offset_right = 150
	penguin_comment_panel.offset_top = 150
	penguin_comment_panel.offset_bottom = 190
	penguin_comment_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.12, 0.24, 0.86), Color(0.35, 0.85, 1.0, 0.55), 12, 1, 8, true))
	root.add_child(penguin_comment_panel)
	var box := _vbox(penguin_comment_panel, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	penguin_comment_label = _label("", bold_font, 15, C_WHITE)
	penguin_comment_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	penguin_comment_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(penguin_comment_label)


func set_vignette(intensity: float, frost: float) -> void:
	if low_hp_vignette_rect == null or not is_instance_valid(low_hp_vignette_rect):
		return
	var mat := low_hp_vignette_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("intensity", intensity)
		mat.set_shader_parameter("frost", frost)


func show_penguin_comment(text: String) -> void:
	if penguin_comment_panel == null:
		return
	penguin_comment_label.text = text
	penguin_comment_panel.visible = true
	penguin_comment_panel.modulate = Color(1, 1, 1, 1)
	penguin_comment_timer = 2.5


func _update_penguin_comment(delta: float) -> void:
	if penguin_comment_timer <= 0.0:
		return
	penguin_comment_timer -= delta
	if penguin_comment_timer <= 0.0:
		if penguin_comment_panel != null:
			penguin_comment_panel.visible = false


func _show_next_achievement_toast() -> void:
	if achievement_toast_panel == null:
		return
	if _toast_blocked_by_overlay():
		achievement_toast_active = false
		achievement_toast_timer = 0.0
		achievement_toast_panel.visible = false
		return
	if achievement_toast_queue.is_empty():
		achievement_toast_active = false
		achievement_toast_timer = 0.0
		_achievement_toast_current = {}
		achievement_toast_panel.visible = false
		return
	var item: Dictionary = achievement_toast_queue.pop_front()
	_achievement_toast_current = item.duplicate()
	achievement_toast_active = true
	achievement_toast_timer = 2.5
	achievement_toast_label.text = "Достижение получено: %s" % String(item.get("title", ""))
	achievement_toast_reward.text = "+%d монет магазина" % int(item.get("reward", 30))
	# Sit below the boss bar when a boss is on screen so the two never overlap.
	var top_off: float = 152.0 if (boss_panel != null and boss_panel.visible) else 86.0
	achievement_toast_panel.offset_top = top_off
	achievement_toast_panel.offset_bottom = top_off + 60.0
	achievement_toast_panel.visible = true
	achievement_toast_panel.modulate = Color(1, 1, 1, 1)


func _update_achievement_toast(delta: float) -> void:
	if _toast_blocked_by_overlay():
		if achievement_toast_active:
			_suspend_achievement_toast()
		return
	if not achievement_toast_active:
		if not achievement_toast_queue.is_empty():
			_show_next_achievement_toast()
		return
	achievement_toast_timer -= delta
	if achievement_toast_timer <= 0.0:
		achievement_toast_active = false
		_achievement_toast_current = {}
		if achievement_toast_panel != null:
			achievement_toast_panel.visible = false
		if not achievement_toast_queue.is_empty():
			_show_next_achievement_toast()


func _build_toast() -> void:
	toast_layer = Control.new()
	toast_layer.name = "ToastLayer"
	toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_layer)
	toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Small unobtrusive note just above the collected items tray.
	toast_panel = PanelContainer.new()
	toast_panel.name = "Toast"
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 1.0
	toast_panel.anchor_bottom = 1.0
	toast_panel.offset_left = -280
	toast_panel.offset_right = 280
	toast_panel.offset_top = -196
	toast_panel.offset_bottom = -126
	toast_layer.add_child(toast_panel)
	var box := _vbox(toast_panel, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	toast_title = _label("", title_font, 10, C_CYAN)
	toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(toast_title)
	toast_name = _label("", title_font, 17, C_WHITE)
	toast_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(toast_name)
	toast_desc = _label("", body_font, 12, Color("#d9ebfb"))
	toast_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(toast_desc)


func show_toast(title_text: String, name_text: String, desc_text: String, accent: Color, duration: float = 2.8) -> void:
	if toast_panel == null:
		return
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast_panel.add_theme_stylebox_override("panel", _style(Color(0.035, 0.09, 0.19, 0.72), Color(accent.r, accent.g, accent.b, 0.45), 12, 1, 6, true))
	toast_title.text = title_text
	toast_title.add_theme_color_override("font_color", accent)
	toast_name.text = name_text
	toast_desc.text = desc_text
	toast_panel.visible = true
	toast_panel.modulate = Color(1, 1, 1, 0.9)
	toast_tween = create_tween()
	toast_tween.tween_interval(clampf(duration, 0.9, 2.0))
	toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.35)
	toast_tween.tween_callback(hide_toast)


func hide_toast() -> void:
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	if toast_panel != null:
		toast_panel.visible = false
		toast_panel.modulate = Color(1, 1, 1, 1)


# ===========================================================================
# Meta overlays: shop, achievements, settings (opened from the main menu)
# ===========================================================================

func _build_meta_overlays() -> void:
	var shop_modal := _create_modal("ShopOverlay", Vector2(1160, 620))
	shop_overlay = shop_modal["overlay"]
	shop_body = shop_modal["body"]

	var heroes_modal := _create_modal("HeroesOverlay", Vector2(1220, 700))
	heroes_overlay = heroes_modal["overlay"]
	heroes_body = heroes_modal["body"]

	var ach_modal := _create_modal("AchievementsOverlay", Vector2(1040, 660))
	achievements_overlay = ach_modal["overlay"]
	achievements_body = ach_modal["body"]

	var set_modal := _create_modal("SettingsOverlay", Vector2(660, 520))
	settings_overlay = set_modal["overlay"]
	settings_body = set_modal["body"]


func _create_modal(modal_name: String, panel_size: Vector2) -> Dictionary:
	var overlay := Control.new()
	overlay.name = modal_name
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.07, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.04, 0.1, 0.21, 0.98), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.42), 26, 2, 20))
	panel.custom_minimum_size = panel_size
	center.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	return {"overlay": overlay, "body": body}


func _clear_box(box: Node) -> void:
	if box == null:
		return
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func refresh_menu_meta() -> void:
	if menu_fish_label == null:
		return
	var meta = get_node_or_null("/root/Meta")
	if meta == null:
		return
	var best := float(meta.stats.get("best_time", 0.0))
	var ach = get_node_or_null("/root/Achievements")
	var ach_text := ""
	if ach != null:
		ach_text = "   •   ОТКРЫТО %d ИЗ %d" % [ach.unlocked_count(), ach.total_count()]
	menu_fish_label.text = "РЫБКИ: %d   •   РЕКОРД: %s   •   ЗАБЕГОВ: %d%s" % [int(meta.fish), GameConfig.format_timer(best), int(meta.stats.get("runs", 0)), ach_text]


func _any_meta_overlay_visible() -> bool:
	return (heroes_overlay != null and heroes_overlay.visible) or (shop_overlay != null and shop_overlay.visible) or (achievements_overlay != null and achievements_overlay.visible) or (settings_overlay != null and settings_overlay.visible)


func _hide_meta_overlays() -> void:
	for overlay in [heroes_overlay, shop_overlay, achievements_overlay, settings_overlay]:
		if overlay != null:
			overlay.visible = false


func _open_heroes() -> void:
	_suspend_achievement_toast()
	_pause_before_meta = pause_overlay.visible
	_hide_meta_overlays()
	_hero_preview_id = ""
	_hero_preview_yaw = 0.0
	_hero_dragging = false
	_refresh_heroes()
	heroes_overlay.visible = true
	pause_overlay.visible = false
	ui_sound.emit("ui_click")


func _open_shop() -> void:
	_suspend_achievement_toast()
	_pause_before_meta = pause_overlay.visible
	_hide_meta_overlays()
	_refresh_shop()
	shop_overlay.visible = true
	pause_overlay.visible = false
	ui_sound.emit("ui_click")


func _open_achievements() -> void:
	_suspend_achievement_toast()
	_pause_before_meta = pause_overlay.visible
	_hide_meta_overlays()
	_refresh_achievements()
	achievements_overlay.visible = true
	pause_overlay.visible = false
	ui_sound.emit("ui_click")


func _open_settings() -> void:
	_suspend_achievement_toast()
	_pause_before_meta = pause_overlay.visible
	_hide_meta_overlays()
	_refresh_settings()
	settings_overlay.visible = true
	pause_overlay.visible = false
	ui_sound.emit("ui_click")


func _close_meta_overlays() -> void:
	_hide_meta_overlays()
	if _pause_before_meta:
		pause_overlay.visible = true
	_pause_before_meta = false
	refresh_menu_meta()
	ui_sound.emit("ui_click")


func _modal_header(body: VBoxContainer, title_text: String, subtitle_text: String, close_callback: Callable, balance_text: String = "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	body.add_child(row)
	var title := _label(title_text, title_font, 36, C_GOLD)
	row.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	if balance_text != "":
		var balance := _label(balance_text, title_font, 22, C_CYAN)
		balance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(balance)
		_shop_balance_label = balance
	var close_btn := Button.new()
	close_btn.text = "ЗАКРЫТЬ"
	close_btn.custom_minimum_size = Vector2(136, 42)
	close_btn.focus_mode = Control.FOCUS_NONE
	_apply_button_theme(close_btn, Color(0.08, 0.2, 0.37, 1.0), Color(0.11, 0.27, 0.48, 1.0), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.6), C_WHITE, title_font, 15, 12)
	close_btn.pressed.connect(close_callback)
	row.add_child(close_btn)
	if subtitle_text != "":
		var sub := _label(subtitle_text, body_font, 14, C_MUTED)
		body.add_child(sub)


func _section_title(text_value: String, accent: Color) -> Label:
	return _label(text_value, title_font, 18, accent)


# Portrait of the hero for the heroes menu: res://assets/ui/hero_<hero_id>.png.
# Every new hero only needs its own picture with that name; without a picture
# the card shows a letter badge in the hero accent colour.
func _hero_portrait(hero_id: String, accent: Color) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _style(Color(0.07, 0.16, 0.31, 1.0), Color(accent.r, accent.g, accent.b, 1.0), 16, 2, 6, false))
	frame.custom_minimum_size = Vector2(164, 164)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var path := "res://assets/ui/hero_%s.png" % hero_id
	if ResourceLoader.exists(path):
		var rect := TextureRect.new()
		rect.texture = load(path)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(152, 152)
		rect.modulate = Color.WHITE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(rect)
	else:
		var letter := _label(hero_id.substr(0, 1).to_upper(), title_font, 68, accent)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(letter)
	return frame


func _shop_card_style(accent: Color) -> StyleBoxFlat:
	var sb := _style(Color(0.055, 0.13, 0.25, 0.92), Color(accent.r, accent.g, accent.b, 0.32), 12, 1, 9, false)
	return sb


func _small_action_button(accent: Color, enabled: bool, text_value: String) -> Button:
	var btn := Button.new()
	btn.text = text_value
	btn.custom_minimum_size = Vector2(0, 30)
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = not enabled
	btn.clip_text = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	_apply_button_theme(btn, Color(accent.r, accent.g, accent.b, 0.24), Color(accent.r, accent.g, accent.b, 0.42), Color(accent.r, accent.g, accent.b, 0.8), C_WHITE, title_font, 12, 6)
	if not enabled:
		btn.add_theme_color_override("font_disabled_color", C_MUTED)
		btn.add_theme_stylebox_override("disabled", _style(Color(0.06, 0.1, 0.18, 0.9), Color(accent.r, accent.g, accent.b, 0.16), 10, 1, 10, false))
	return btn


func _shop_tab_button(text_value: String, tab_id: String, accent: Color, active: bool) -> Button:
	var btn := Button.new()
	btn.text = text_value
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 40)
	if active:
		_apply_button_theme(btn, Color(accent.r, accent.g, accent.b, 0.34), Color(accent.r, accent.g, accent.b, 0.5), accent, C_WHITE, title_font, 15, 12)
	else:
		_apply_button_theme(btn, Color(0.06, 0.13, 0.24, 0.9), Color(0.09, 0.2, 0.35, 0.95), Color(accent.r, accent.g, accent.b, 0.35), C_MUTED, title_font, 15, 12)
	btn.pressed.connect(_on_shop_tab_pressed.bind(tab_id))
	return btn


func _on_shop_tab_pressed(tab_id: String) -> void:
	if shop_tab == tab_id:
		return
	shop_tab = tab_id
	ui_sound.emit("ui_click")
	_refresh_shop()


func _refresh_shop() -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta == null or shop_body == null:
		return
	if shop_tab != "upgrades" and shop_tab != "items":
		shop_tab = "items"
	_clear_box(shop_body)
	_shop_item_buttons.clear()
	_modal_header(shop_body, "МАГАЗИН", "Рыбки сохраняются между забегами. Купленное оружие и предметы можно включать и выключать здесь.", _close_meta_overlays, "РЫБКИ: %d" % int(meta.fish))

	var unlocked_weapons := 0
	for wid in GameConfig.EXTRA_WEAPON_ORDER:
		if meta.is_weapon_unlocked(String(wid)):
			unlocked_weapons += 1
	var unlocked_items := 0
	for id in GameConfig.ITEM_ORDER:
		if meta.is_item_unlocked(String(id)):
			unlocked_items += 1

	# Separate page per category: permanent upgrades, weapons and passive items.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	shop_body.add_child(tabs)
	tabs.add_child(_shop_tab_button("УЛУЧШЕНИЯ", "upgrades", C_GOLD, shop_tab == "upgrades"))
	_shop_items_tab = _shop_tab_button("ПРЕДМЕТЫ  %d/%d" % [unlocked_items, GameConfig.ITEM_ORDER.size()], "items", Color("#c79bff"), shop_tab == "items")
	tabs.add_child(_shop_items_tab)

	var hint_text := ""
	var hint_color := C_MUTED
	if shop_tab == "upgrades":
		hint_text = "Постоянные улучшения: действуют в каждом забеге и растут в цене с каждым уровнем."
	elif shop_tab == "weapons":
		hint_text = "Оружие: здесь его открывают и включают или выключают. В забег попадает активное включённое оружие, пока хватает ячеек."
		hint_color = Color("#8fd3ff")
	else:
		hint_text = "Пассивные предметы: выпадают из сундуков и у торговца. Открытые предметы можно выключить, тогда они не выпадают."
		hint_color = Color("#c79bff")
	var hint := _label(hint_text, body_font, 13, hint_color)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_body.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 396)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	if shop_tab == "upgrades":
		for id in GameConfig.META_UPGRADE_ORDER:
			grid.add_child(_make_upgrade_shop_row(meta, String(id)))
	else:
		# Bought items are shown on top (common -> legendary), not bought after them.
		var rarity_rank := {"common": 0, "uncommon": 1, "rare": 2, "epic": 3, "legendary": 4}
		var ids: Array = []
		for id in GameConfig.ITEM_ORDER:
			ids.append(String(id))
		ids.sort_custom(func(a, b):
			var ua := 1 if meta.is_item_unlocked(a) else 0
			var ub := 1 if meta.is_item_unlocked(b) else 0
			if ua != ub:
				return ua > ub
			var ra := int(rarity_rank.get(String(GameConfig.PASSIVE_ITEMS[a].get("rarity", "common")), 0))
			var rb := int(rarity_rank.get(String(GameConfig.PASSIVE_ITEMS[b].get("rarity", "common")), 0))
			if ra != rb:
				return ra < rb
			return GameConfig.ITEM_ORDER.find(a) < GameConfig.ITEM_ORDER.find(b)
		)
		for id in ids:
			grid.add_child(_make_item_shop_row(meta, String(id)))


## One compact grid card (about 1/6 of the window width): icon and badge on
## top, then the name, the description and the action at the bottom.
func _make_shop_card(accent: Color, icon_kind: String, rarity_color: Color, title_text: String, badge_text: String, badge_color: Color, desc_text: String, foot_text: String, foot_color: Color, locked: bool, action_text: String, action_enabled: bool, action: Callable, register_id: String = "", icon_key: String = "") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _shop_card_style(accent))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(166, 0)
	var box := _vbox(panel, 3)
	var top := _hbox(box, 6)
	var icon := ItemIcon.new()
	top.add_child(icon)
	icon.setup(icon_kind, accent, rarity_color, 44.0, icon_key if icon_key != "" else register_id)
	if locked:
		icon.modulate = Color(1, 1, 1, 0.45)
	var badge := _label(badge_text, title_font, 11, badge_color)
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(badge)
	var title := _label(title_text, bold_font, 13, C_WHITE)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var desc := _label(desc_text, body_font, 11, C_MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(desc)
	if foot_text != "":
		var foot := _label(foot_text, body_font, 11, foot_color)
		foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(foot)
	if action_text != "":
		var btn := _small_action_button(accent, action_enabled, action_text)
		btn.pressed.connect(action)
		box.add_child(btn)
		if register_id != "":
			_shop_item_buttons[register_id] = btn
	return panel


func _make_upgrade_shop_row(meta, id: String) -> PanelContainer:
	var def: Dictionary = GameConfig.META_UPGRADES[id]
	var accent: Color = def["accent"]
	var level := int(meta.get_upgrade_level(id))
	var max_level := int(meta.get_max_level(id)) if meta.has_method("get_max_level") else int(def["max_level"])
	var cost := int(meta.upgrade_cost(id))
	var maxed := level >= max_level
	var can_buy := not maxed and int(meta.fish) >= cost
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	var foot := "МАКС. УРОВЕНЬ" if maxed else ""
	var action_text := "" if maxed else "КУПИТЬ  •  %d" % cost
	return _make_shop_card(accent, String(def.get("icon", "damage")), rarity["color"], String(def["title"]), "УР. %d/%d" % [level, max_level], accent, String(def["desc"]), foot, accent, false, action_text, can_buy, _on_buy_upgrade.bind(id), "", "upg_" + id)


func _make_weapon_shop_row(meta, id: String) -> PanelContainer:
	var def: Dictionary = GameConfig.EXTRA_WEAPONS[id]
	var accent: Color = def["accent"]
	var unlocked: bool = meta.is_weapon_unlocked(id)
	var enabled: bool = meta.is_weapon_enabled(id)
	var cost := int(meta.weapon_cost(id))
	var weapon_rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	if unlocked:
		if enabled:
			return _make_shop_card(accent, String(def.get("icon", "damage")), weapon_rarity["color"], String(def["title"]), "ВКЛ", C_GREEN, String(def["desc"]), "Включено: действует в каждом забеге", Color(0.65, 0.9, 0.75, 0.9), false, "ВЫКЛЮЧИТЬ", true, _on_toggle_weapon.bind(id), id)
		return _make_shop_card(accent, String(def.get("icon", "damage")), weapon_rarity["color"], String(def["title"]), "ВЫКЛ", C_MUTED, String(def["desc"]), "Выключено: не действует в забеге", C_MUTED, true, "ВКЛЮЧИТЬ", true, _on_toggle_weapon.bind(id), id)
	var can := int(meta.fish) >= cost
	return _make_shop_card(accent, String(def.get("icon", "damage")), weapon_rarity["color"], String(def["title"]), "ЗАКРЫТО", C_MUTED, String(def["desc"]), "", C_MUTED, true, "ОТКРЫТЬ  •  %d" % cost, can, _on_unlock_weapon.bind(id), id)


func _make_item_shop_row(meta, id: String) -> PanelContainer:
	var def: Dictionary = GameConfig.PASSIVE_ITEMS[id]
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	var accent: Color = def.get("accent", rarity["color"])
	var unlocked: bool = meta.is_item_unlocked(id)
	var enabled: bool = meta.is_item_enabled(id)
	var cost := int(meta.item_cost(id))
	if unlocked:
		if enabled:
			return _make_shop_card(accent, String(def.get("icon", "damage")), rarity["color"], String(def["title"]), String(rarity["title"]), rarity["color"], String(def["desc"]), "Включено: выпадает из сундуков и у торговца", Color(0.65, 0.9, 0.75, 0.9), false, "ВЫКЛЮЧИТЬ", true, _on_toggle_item.bind(id), id)
		return _make_shop_card(accent, String(def.get("icon", "damage")), rarity["color"], String(def["title"]), "ВЫКЛ", C_MUTED, String(def["desc"]), "Выключено: не выпадает в забеге", C_MUTED, true, "ВКЛЮЧИТЬ", true, _on_toggle_item.bind(id), id)
	var can := int(meta.fish) >= cost
	return _make_shop_card(accent, String(def.get("icon", "damage")), rarity["color"], String(def["title"]), String(rarity["title"]), rarity["color"], String(def["desc"]), "", C_MUTED, true, "ОТКРЫТЬ  •  %d" % cost, can, _on_unlock_item.bind(id), id)


func _on_toggle_weapon(id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.set_weapon_enabled(id, not meta.is_weapon_enabled(id)):
		ui_sound.emit("ui_click")
		refresh_menu_meta()
		_refresh_shop()


func _on_toggle_item(id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.set_item_enabled(id, not meta.is_item_enabled(id)):
		ui_sound.emit("ui_click")
		refresh_menu_meta()
		_refresh_shop()


func _on_buy_upgrade(id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.buy_upgrade(id):
		ui_sound.emit("buy")
		refresh_menu_meta()
		_refresh_shop()
	else:
		ui_sound.emit("deny")


func _on_unlock_weapon(id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.unlock_weapon(id):
		ui_sound.emit("buy")
		refresh_menu_meta()
		_refresh_shop()
	else:
		ui_sound.emit("deny")


func _on_unlock_item(id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.unlock_item(id):
		ui_sound.emit("buy")
		refresh_menu_meta()
		_refresh_shop()
	else:
		ui_sound.emit("deny")


func _refresh_heroes() -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta == null or heroes_body == null:
		return
	_clear_box(heroes_body)
	_hero_model_holder = null
	_hero_viewport = null
	if _hero_preview_id == "" or not GameConfig.HEROES.has(_hero_preview_id):
		_hero_preview_id = String(meta.get_selected_hero())
	var selected_id: String = String(meta.get_selected_hero())
	_modal_header(heroes_body, "ГЕРОИ", "Слева — все герои. Нажми на героя, чтобы посмотреть его 3D-модель и навыки. Модель можно крутить мышью. Выбор применяется только после нажатия «Подтвердить выбор».", _close_meta_overlays, "РЫБКИ: %d" % int(meta.fish))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	heroes_body.add_child(row)

	# --- left: full hero pool -------------------------------------------
	var left_panel := PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", _style(Color(0.045, 0.11, 0.22, 0.9), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.25), 14, 1, 8, false))
	left_panel.custom_minimum_size = Vector2(356, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(left_panel)
	var left_vbox := _vbox(left_panel, 6)
	left_vbox.add_child(_section_title("ВСЕ ГЕРОИ  %d" % GameConfig.HERO_ORDER.size(), C_CYAN))
	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.custom_minimum_size = Vector2(0, 500)
	left_vbox.add_child(left_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(list)
	for raw_hid in GameConfig.HERO_ORDER:
		var hid := String(raw_hid)
		list.add_child(_make_hero_list_button(meta, hid, hid == _hero_preview_id, hid == selected_id))

	# --- right: 3D view, skills, confirm button --------------------------
	var right_panel := PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", _style(Color(0.045, 0.11, 0.22, 0.9), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.25), 14, 1, 10, false))
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(right_panel)
	var right_vbox := _vbox(right_panel, 8)
	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vbox.add_child(right_scroll)
	var right_content := VBoxContainer.new()
	right_content.add_theme_constant_override("separation", 6)
	right_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(right_content)

	var hero: Dictionary = GameConfig.HEROES[_hero_preview_id]
	var accent: Color = hero["accent"]
	_build_hero_preview(right_content, meta, _hero_preview_id)

	var hname := _label(String(hero["title"]).to_upper(), title_font, 26, C_WHITE)
	right_content.add_child(hname)
	var hstat := _label("СПОСОБНОСТИ: %d/%d" % [_hero_unlocked_count(meta, _hero_preview_id), hero["abilities"].size()], title_font, 13, accent)
	right_content.add_child(hstat)
	var hdesc := _label(String(hero["desc"]), body_font, 13, C_MUTED)
	hdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_content.add_child(hdesc)

	var base: Dictionary = GameConfig.find_weapon(String(hero["base_weapon"]))
	var base_row := _hbox(right_content, 9)
	var base_icon := ItemIcon.new()
	base_row.add_child(base_icon)
	base_icon.setup(String(base.get("icon", "fish")), base.get("accent", C_GOLD), Color("#ffd166"), 46.0, String(hero["base_weapon"]))
	var base_box := _vbox(base_row, 2)
	base_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var base_head := _hbox(base_box, 6)
	var base_title := _label(String(base.get("title", "")), bold_font, 15, C_WHITE)
	base_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_head.add_child(base_title)
	base_head.add_child(_label("ОСНОВНОЕ  •  ВСЕГДА С ГЕРОЕМ", title_font, 12, C_GOLD))
	base_box.add_child(_label(String(base.get("desc", "")), body_font, 12, C_MUTED))

	# Compact row of three ability icons with tooltips.
	var ability_icon_row := _hbox(right_content, 8)
	for wid in hero["abilities"]:
		var aid := String(wid)
		var adef: Dictionary = GameConfig.EXTRA_WEAPONS.get(aid, {})
		if adef.is_empty():
			continue
		var aicon := ItemIcon.new()
		ability_icon_row.add_child(aicon)
		var aaccent: Color = adef.get("accent", C_GOLD)
		var ararity: Dictionary = GameConfig.rarity_info(String(adef.get("rarity", "common")))
		aicon.setup(String(adef.get("icon", "damage")), aaccent, ararity["color"], 40.0, aid)
		aicon.tooltip_text = String(adef.get("title", aid)) + "  •  " + String(adef.get("desc", ""))
		aicon.mouse_filter = Control.MOUSE_FILTER_STOP

	# Full ability cards below.
	right_content.add_child(_section_title("СПОСОБНОСТИ ГЕРОЯ", accent))
	var ability_grid := GridContainer.new()
	ability_grid.columns = 3
	ability_grid.add_theme_constant_override("h_separation", 8)
	ability_grid.add_theme_constant_override("v_separation", 8)
	ability_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_content.add_child(ability_grid)
	for wid in hero["abilities"]:
		ability_grid.add_child(_make_hero_ability_card(meta, String(wid)))

	# --- confirm row (bottom right) --------------------------------------
	var confirm_row := HBoxContainer.new()
	confirm_row.add_theme_constant_override("separation", 8)
	right_vbox.add_child(confirm_row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_row.add_child(spacer)
	var already: bool = _hero_preview_id == selected_id
	var confirm_btn := Button.new()
	confirm_btn.text = "ГЕРОЙ ВЫБРАН" if already else "ПОДТВЕРДИТЬ ВЫБОР"
	confirm_btn.disabled = already
	confirm_btn.focus_mode = Control.FOCUS_NONE
	confirm_btn.custom_minimum_size = Vector2(260, 46)
	confirm_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not already else Control.CURSOR_ARROW
	_apply_button_theme(confirm_btn, Color(accent.r, accent.g, accent.b, 0.34), Color(accent.r, accent.g, accent.b, 0.5), accent, C_WHITE, title_font, 15, 12)
	if already:
		confirm_btn.add_theme_color_override("font_disabled_color", C_GREEN)
		confirm_btn.add_theme_stylebox_override("disabled", _style(Color(0.06, 0.14, 0.24, 0.9), Color(C_GREEN.r, C_GREEN.g, C_GREEN.b, 0.45), 12, 1, 10, false))
	else:
		confirm_btn.pressed.connect(_on_confirm_hero.bind(_hero_preview_id))
	confirm_row.add_child(confirm_btn)


func _hero_unlocked_count(meta, hid: String) -> int:
	var count := 0
	for wid in GameConfig.HEROES[hid]["abilities"]:
		if meta.is_weapon_unlocked(String(wid)):
			count += 1
	return count


func _hero_list_portrait(hero_id: String, accent: Color, sz: float = 54.0) -> Control:
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", _style(Color(0.07, 0.16, 0.31, 1.0), Color(accent.r, accent.g, accent.b, 1.0), 10, 2, 5, false))
	holder.custom_minimum_size = Vector2(sz, sz)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var path := "res://assets/ui/hero_%s.png" % hero_id
	if ResourceLoader.exists(path):
		var rect := TextureRect.new()
		rect.texture = load(path)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.custom_minimum_size = Vector2(sz - 8.0, sz - 8.0)
		rect.modulate = Color.WHITE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(rect)
	else:
		var letter := _label(hero_id.substr(0, 1).to_upper(), title_font, int(sz * 0.5), accent)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(letter)
	return holder


func _make_hero_list_button(meta, hid: String, previewed: bool, selected: bool) -> Button:
	var hero: Dictionary = GameConfig.HEROES[hid]
	var accent: Color = hero["accent"]
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 66)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := Color(0.09, 0.21, 0.38, 1.0) if previewed else Color(0.055, 0.13, 0.25, 1.0)
	var border := accent if previewed else Color(accent.r, accent.g, accent.b, 1.0)
	btn.add_theme_stylebox_override("normal", _style(bg, border, 12, 2 if previewed else 1, 0, false))
	btn.add_theme_stylebox_override("hover", _style(Color(0.11, 0.25, 0.44, 0.98), accent, 12, 2, 0, false))
	btn.add_theme_stylebox_override("pressed", _style(Color(0.07, 0.17, 0.32, 0.98), accent, 12, 2, 0, false))
	btn.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 12, 0, 0, false))
	btn.pressed.connect(_on_hero_preview.bind(hid))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	btn.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := _hbox(margin, 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_hero_list_portrait(hid, accent))
	var txt := _vbox(row, 1)
	txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_lbl := _label(String(hero["title"]).to_upper(), bold_font, 14, C_WHITE)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt.add_child(name_lbl)
	var base_w: Dictionary = GameConfig.find_weapon(String(hero["base_weapon"]))
	if not base_w.is_empty():
		var wicon := ItemIcon.new()
		wicon.setup(String(base_w.get("icon", "")), base_w.get("accent", C_GOLD), Color("#ffd166"), 24.0, String(hero["base_weapon"]))
		wicon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wicon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		wicon.tooltip_text = String(base_w.get("title", ""))
		row.add_child(wicon)
	# Every row keeps a label: the chosen hero shows "ВЫБРАН", the rest "ВЫБРАТЬ".
	var mark := _label("ВЫБРАН" if selected else "ВЫБРАТЬ", title_font, 12, C_GREEN if selected else Color(accent.r, accent.g, accent.b, 0.9))
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	return btn


func _hero_tree_aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[root, root.transform]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var xf: Transform3D = item[1]
		if n is MeshInstance3D:
			var box: AABB = xf * n.get_aabb()
			if first:
				out = box
				first = false
			else:
				out = out.merge(box)
		for ch in n.get_children():
			if ch is Node3D:
				stack.append([ch, xf * ch.transform])
			else:
				stack.append([ch, xf])
	return out


func _build_hero_preview(parent: VBoxContainer, _meta, hid: String) -> void:
	var hero: Dictionary = GameConfig.HEROES[hid]
	var accent: Color = hero["accent"]
	var view_panel := PanelContainer.new()
	view_panel.add_theme_stylebox_override("panel", _style(Color(0.03, 0.08, 0.16, 0.95), Color(accent.r, accent.g, accent.b, 0.45), 16, 2, 4, false))
	view_panel.custom_minimum_size = Vector2(0, 236)
	view_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(view_panel)

	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_STOP
	container.mouse_default_cursor_shape = Control.CURSOR_DRAG
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.gui_input.connect(_on_hero_view_input)
	view_panel.add_child(container)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.size = Vector2(640, 300)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	container.add_child(vp)
	_hero_viewport = vp

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0c2038")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfe6ff")
	env.ambient_light_energy = 0.8
	env_node.environment = env
	vp.add_child(env_node)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, -30.0, 0.0)
	key.light_energy = 1.5
	key.light_color = Color("#fff6e6")
	vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, 150.0, 0.0)
	fill.light_energy = 0.75
	fill.light_color = Color("#9fd8ff")
	vp.add_child(fill)

	var holder := Node3D.new()
	vp.add_child(holder)
	_hero_model_holder = holder
	var preview_model: Node3D = HeroModelFactory.build(hid)
	holder.add_child(preview_model)
	var box := _hero_tree_aabb(preview_model)
	var top := maxf(1.7, box.position.y + box.size.y)
	var cam := Camera3D.new()
	cam.fov = 36.0
	vp.add_child(cam)
	var look_y := top * 0.50
	cam.position = Vector3(0.0, look_y + top * 0.12, maxf(3.4, top * 1.95))
	cam.look_at(Vector3(0.0, look_y, 0.0), Vector3.UP)
	cam.current = true
	holder.rotation.y = _hero_preview_yaw

	var hint := _label("3D-вид как в игре  •  зажми левую кнопку мыши и тяни в сторону, чтобы повернуть героя", body_font, 12, Color(0.7, 0.83, 0.94, 0.85))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(hint)


func _on_hero_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_hero_dragging = event.pressed
	elif event is InputEventMouseMotion and _hero_dragging:
		_hero_preview_yaw += float(event.relative.x) * 0.012
		if _hero_model_holder != null and is_instance_valid(_hero_model_holder):
			_hero_model_holder.rotation.y = _hero_preview_yaw


func _on_hero_preview(hero_id: String) -> void:
	if _hero_preview_id == hero_id:
		return
	_hero_preview_id = hero_id
	_hero_preview_yaw = 0.0
	_hero_dragging = false
	ui_sound.emit("ui_click")
	_refresh_heroes()


func _on_confirm_hero(hero_id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta == null:
		return
	if String(meta.get_selected_hero()) == hero_id:
		return
	if meta.select_hero(hero_id):
		ui_sound.emit("buy")
		_hero_preview_id = hero_id
		refresh_menu_meta()
		var hero: Dictionary = GameConfig.HEROES.get(hero_id, {})
		if hero_name_panel_label != null:
			hero_name_panel_label.text = String(hero.get("title", "ПИНГВИН")).to_upper()
		_refresh_heroes()


## Read-only card of a hero passive skill in the Heroes menu: buying and
## switching on/off happens only in the shop.
func _make_hero_ability_card(meta, id: String) -> PanelContainer:
	var def: Dictionary = GameConfig.EXTRA_WEAPONS.get(id, {})
	if def.is_empty():
		var empty := PanelContainer.new()
		return empty
	var accent: Color = def.get("accent", C_GOLD)
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	var unlocked: bool = meta.is_weapon_unlocked(id)
	var enabled: bool = meta.is_weapon_enabled(id)
	var cost := int(meta.weapon_cost(id))
	if unlocked:
		if enabled:
			return _make_shop_card(accent, String(def.get("icon", "damage")), rarity["color"], String(def.get("title", id)), "ВКЛЮЧЕНО", C_GREEN, String(def.get("desc", "")), "Активно в забеге", Color(0.65, 0.9, 0.75, 0.9), false, "ВЫКЛЮЧИТЬ", true, _on_hero_toggle_ability.bind(id), "", id)
		return _make_shop_card(accent, String(def.get("icon", "damage")), rarity["color"], String(def.get("title", id)), "ВЫКЛЮЧЕНО", C_MUTED, String(def.get("desc", "")), "Выключено: не действует в забеге", C_MUTED, true, "ВКЛЮЧИТЬ", true, _on_hero_toggle_ability.bind(id), "", id)
	var can: bool = int(meta.fish) >= cost
	return _make_shop_card(accent, String(def.get("icon", "damage")), rarity["color"], String(def.get("title", id)), "ЗАКРЫТО", C_MUTED, String(def.get("desc", "")), "", C_MUTED, true, "ОТКРЫТЬ  •  %d" % cost, can, _on_hero_unlock_ability.bind(id), "", id)


## Buy an ability for the previewed hero right from the Heroes menu.
func _on_hero_unlock_ability(id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.unlock_weapon(id):
		ui_sound.emit("buy")
		refresh_menu_meta()
		_refresh_heroes()
	else:
		ui_sound.emit("deny")


func _on_hero_toggle_ability(id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.set_weapon_enabled(id, not meta.is_weapon_enabled(id)):
		ui_sound.emit("ui_click")
		refresh_menu_meta()
		_refresh_heroes()


func _on_select_hero(hero_id: String) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.select_hero(hero_id):
		ui_sound.emit("ui_click")
		refresh_menu_meta()
		_refresh_heroes()


func _refresh_achievements() -> void:
	var ach = get_node_or_null("/root/Achievements")
	var meta = get_node_or_null("/root/Meta")
	if ach == null or achievements_body == null:
		return
	_clear_box(achievements_body)
	var total: int = ach.total_count()
	var done: int = ach.unlocked_count()
	_modal_header(achievements_body, "ДОСТИЖЕНИЯ  %d/%d" % [done, total], "Открыто %d из %d. За каждое достижение — 30 монет магазина." % [done, total], _close_meta_overlays, "РЫБКИ: %d" % (int(meta.fish) if meta != null else 0))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 500)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	achievements_body.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var current_cat := ""
	var grid: GridContainer = null
	# Opened achievements first, then locked ones (within their categories).
	var sorted_defs: Array = ach.defs().duplicate()
	sorted_defs.sort_custom(func(a, b):
		var ua := 1 if ach.is_unlocked(String(a.get("id", ""))) else 0
		var ub := 1 if ach.is_unlocked(String(b.get("id", ""))) else 0
		if ua != ub:
			return ua > ub
		return false
	)
	for def in sorted_defs:
		var cat := String(def.get("category", ""))
		if cat != current_cat:
			current_cat = cat
			var head := _label(cat.to_upper(), title_font, 17, C_GOLD)
			list.add_child(head)
			grid = GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 8)
			grid.add_theme_constant_override("v_separation", 6)
			grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			list.add_child(grid)
		var id := String(def["id"])
		var unlocked: bool = ach.is_unlocked(id)
		var accent: Color = Color("#ffd166") if unlocked else Color("#6f86a3")
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _shop_card_style(accent))
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not unlocked:
			panel.modulate = Color(0.68, 0.75, 0.84, 0.8)
		grid.add_child(panel)
		var box := _vbox(panel, 2)
		var title_row := _hbox(box, 6)
		var title := _label(String(def["title"]), bold_font, 14, C_WHITE if unlocked else C_MUTED)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_row.add_child(title)
		if unlocked:
			title_row.add_child(_label("ОТКРЫТО", title_font, 12, C_GREEN))
		else:
			title_row.add_child(_label("+%d" % int(def.get("reward", 30)), title_font, 12, C_GOLD))
		var desc := _label(String(def["desc"]), body_font, 11, C_MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(desc)
		var prog_row := _hbox(box, 8)
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = ach.get_progress(id) * 100.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.02, 0.05, 0.11, 0.9)
		bg.set_corner_radius_all(4)
		var fill := StyleBoxFlat.new()
		fill.bg_color = accent
		fill.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		prog_row.add_child(bar)
		prog_row.add_child(_label(ach.get_progress_text(id), bold_font, 12, C_WHITE))


func _refresh_settings() -> void:
	if settings_body == null:
		return
	_clear_box(settings_body)
	settings_value_labels.clear()
	var meta = get_node_or_null("/root/Meta")
	var current: Dictionary = meta.settings if meta != null else {"master": 0.85, "music": 0.65, "sfx": 0.85, "quality": "high"}
	_modal_header(settings_body, "НАСТРОЙКИ", "Изменения применяются сразу и сохраняются между запусками.", _close_meta_overlays)

	var rows := [["master", "ОБЩАЯ ГРОМКОСТЬ"], ["music", "МУЗЫКА"], ["sfx", "ЭФФЕКТЫ"]]
	for pair in rows:
		var key: String = pair[0]
		var row := _hbox(settings_body, 14)
		var name_lbl := _label(pair[1], bold_font, 17, C_WHITE)
		name_lbl.custom_minimum_size = Vector2(230, 0)
		row.add_child(name_lbl)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value = roundf(float(current.get(key, 0.8)) * 100.0)
		slider.custom_minimum_size = Vector2(0, 30)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.06, 0.13, 0.25, 0.95)
		track.set_corner_radius_all(5)
		track.content_margin_top = 5.0
		track.content_margin_bottom = 5.0
		var fill := StyleBoxFlat.new()
		fill.bg_color = C_CYAN
		fill.set_corner_radius_all(5)
		fill.content_margin_top = 5.0
		fill.content_margin_bottom = 5.0
		slider.add_theme_stylebox_override("slider", track)
		slider.add_theme_stylebox_override("grabber_area", fill)
		slider.add_theme_stylebox_override("grabber_area_highlight", fill)
		row.add_child(slider)
		var value_lbl := _label("%d%%" % int(round(slider.value)), bold_font, 16, C_CYAN)
		value_lbl.custom_minimum_size = Vector2(58, 0)
		value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_lbl)
		settings_value_labels[key] = value_lbl
		slider.value_changed.connect(_on_volume_slider_changed.bind(key))

	var qrow := _hbox(settings_body, 14)
	var qname := _label("КАЧЕСТВО ГРАФИКИ", bold_font, 17, C_WHITE)
	qname.custom_minimum_size = Vector2(230, 0)
	qrow.add_child(qname)
	var quality_keys := ["low", "medium", "high"]
	var quality_titles := ["Низкое", "Среднее", "Высокое"]
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(230, 42)
	opt.focus_mode = Control.FOCUS_NONE
	_apply_button_theme(opt, Color(0.08, 0.2, 0.37, 1.0), Color(0.11, 0.27, 0.48, 1.0), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.6), C_WHITE, title_font, 16, 12)
	for i in quality_titles.size():
		opt.add_item(quality_titles[i], i)
	var q_index := quality_keys.find(String(current.get("quality", "high")))
	opt.select(maxi(0, q_index))
	opt.item_selected.connect(_on_quality_selected)
	qrow.add_child(opt)

	# Camera rotation mode: free mouse look or only while RMB is held.
	var crow := _hbox(settings_body, 14)
	var cname := _label("ВРАЩЕНИЕ КАМЕРЫ", bold_font, 17, C_WHITE)
	cname.custom_minimum_size = Vector2(230, 0)
	crow.add_child(cname)
	var camera_keys := ["free", "rmb"]
	var camera_titles := ["Свободно, за мышью", "При зажатой ПКМ"]
	var cam_opt := OptionButton.new()
	cam_opt.custom_minimum_size = Vector2(230, 42)
	cam_opt.focus_mode = Control.FOCUS_NONE
	_apply_button_theme(cam_opt, Color(0.08, 0.2, 0.37, 1.0), Color(0.11, 0.27, 0.48, 1.0), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.6), C_WHITE, title_font, 16, 12)
	for i in camera_titles.size():
		cam_opt.add_item(camera_titles[i], i)
	var c_index := camera_keys.find(String(current.get("camera_mode", "free")))
	cam_opt.select(maxi(0, c_index))
	cam_opt.item_selected.connect(_on_camera_mode_selected)
	crow.add_child(cam_opt)

	# Autopause toggle.
	var arow := _hbox(settings_body, 14)
	var aname := _label("АВТОПАУЗА ПРИ СВОРАЧИВАНИИ", bold_font, 17, C_WHITE)
	aname.custom_minimum_size = Vector2(230, 0)
	arow.add_child(aname)
	var cb := CheckButton.new()
	cb.button_pressed = bool(current.get("autopause", true))
	cb.text = ""
	cb.toggled.connect(func(pressed: bool) -> void: settings_changed.emit("autopause", pressed))
	arow.add_child(cb)
	var ahint := _label("F10 — скрыть/показать HUD во время забега.", body_font, 13, C_MUTED)
	ahint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings_body.add_child(ahint)

	# Show item choice toggle.
	var crow2 := _hbox(settings_body, 14)
	var cname2 := _label("ПОКАЗЫВАТЬ ВЫБОР ПРЕДМЕТА", bold_font, 17, C_WHITE)
	cname2.custom_minimum_size = Vector2(230, 0)
	crow2.add_child(cname2)
	var cb2 := CheckButton.new()
	cb2.button_pressed = bool(current.get("show_item_choice", true))
	cb2.text = ""
	cb2.toggled.connect(func(pressed: bool) -> void: settings_changed.emit("show_item_choice", pressed))
	crow2.add_child(cb2)
	var chint := _label("Выкл — автовыбор самого редкого предмета без окон.", body_font, 13, C_MUTED)
	chint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings_body.add_child(chint)

	var note := _label("Низкое качество отключает тени, свечение и сглаживание — помогает на слабых видеокартах. Громкость музыки и эффектов регулируется отдельно.", body_font, 13.5, C_MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(580, 0)
	settings_body.add_child(note)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings_body.add_child(gap)
	var hint := _label("Escape или кнопка «Закрыть» — вернуться в меню", body_font, 13, Color(0.8, 0.9, 1.0, 0.65))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_body.add_child(hint)


func _on_volume_slider_changed(value: float, key: String) -> void:
	var lbl = settings_value_labels.get(key)
	if lbl != null:
		lbl.text = "%d%%" % int(round(value))
	settings_changed.emit(key, value / 100.0)


func _on_quality_selected(index: int) -> void:
	var quality_keys := ["low", "medium", "high"]
	settings_changed.emit("quality", quality_keys[clampi(index, 0, 2)])
	ui_sound.emit("ui_click")


func _on_camera_mode_selected(index: int) -> void:
	var camera_keys := ["free", "rmb"]
	settings_changed.emit("camera_mode", camera_keys[clampi(index, 0, 1)])
	ui_sound.emit("ui_click")

