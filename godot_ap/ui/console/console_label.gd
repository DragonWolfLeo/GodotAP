@tool extends Label

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _BaseConsole := _AP._BaseConsole
const _ConsoleLabel := _AP._ConsoleLabel
const _DataCache := _AP._DataCache
const _FontStorage := _AP._FontStorage
const _NetworkPlayer := _AP._NetworkPlayer

static func _get_scene() -> PackedScene:
	if Engine.is_editor_hint():
		return load((_ConsoleLabel as GDScript).resource_path.replace(".gd", ".tscn"))
	var dict: Dictionary = Engine.get_singleton(&"GodotAPGlobal").dict
	if not dict.has(&"CONSOLE_LABEL_SCENE"):
		dict[&"CONSOLE_LABEL_SCENE"] = load((_ConsoleLabel as GDScript).resource_path.replace(".gd", ".tscn"))
	return dict[&"CONSOLE_LABEL_SCENE"]

signal clicked(index: MouseButton)
signal changed_rich_color(color: _AP.RICH_COLOR)

func _get_color() -> Color:
	return _AP.get_rich_color(self, rich_color)

var bold: bool = false :
	set(val):
		if bold == val: return
		bold = val
		_notification(NOTIFICATION_THEME_CHANGED)
var italic: bool = false :
	set(val):
		if italic == val: return
		italic = val
		_notification(NOTIFICATION_THEME_CHANGED)
var wrapping: bool = true :
	set(val):
		if wrapping == val: return
		wrapping = val
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if val:
			size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		refresh_size()
var rich_color := _AP.RICH_COLOR.NIL : set = set_rich_color, get = get_rich_color
var color_override := ""

func get_rich_color() -> _AP.RICH_COLOR:
	return rich_color
func set_rich_color(c: _AP.RICH_COLOR) -> void:
	rich_color = c
	refresh_color()
	changed_rich_color.emit(c)

func _init() -> void:
	theme_type_variation = "Console_Label"
	color_override = ""
	_notification(NOTIFICATION_THEME_CHANGED)

func _ready() -> void:
	refresh_color()
	refresh_size()
func refresh_color() -> void:
	if color_override.is_empty():
		if rich_color == _AP.RICH_COLOR.NIL:
			if has_theme_color_override("font_color"):
				remove_theme_color_override("font_color")
				queue_redraw()
		elif (not has_theme_color_override("font_color") or
			get_theme_color("font_color") != _get_color()):
			add_theme_color_override("font_color", _get_color())
			queue_redraw()
	else:
		var c := _AP.color_from_name(self, color_override)
		if get_theme_color("font_color") != c:
			add_theme_color_override("font_color", c)
			queue_redraw()
func refresh_size() -> void:
	var minsz := Vector2()
	if not wrapping:
		minsz = get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size"))
		if global_position.x + minsz.x > _parent_global_rect.end.x:
			minsz.x = _parent_global_rect.end.x - global_position.x
		if global_position.y + minsz.y > _parent_global_rect.end.y:
			minsz.y = _parent_global_rect.end.y - global_position.y
	if not minsz.is_equal_approx(custom_minimum_size):
		custom_minimum_size = minsz
func set_content(new_text: String, new_ttip := "") -> void:
	text = new_text
	tooltip_text = new_ttip
	refresh_size()

static func make(txt: String, ttip := "") -> _ConsoleLabel:
	var ret := _get_scene().instantiate()
	ret.set_content(txt, ttip)
	return ret

static func make_rich(txt: String, col: _AP.RICH_COLOR, ttip := "") -> _ConsoleLabel:
	var ret := make(txt, ttip)
	ret.rich_color = col
	return ret
static func make_special(txt: String, col: _AP.SPECIAL_COLOR, ttip := "") -> _ConsoleLabel:
	var ret := make(txt, ttip)
	ret.rich_color = _AP.special_to_rich_color(col, ret.rich_color)
	return ret
static func make_custom(txt: String, col, ttip := "") -> _ConsoleLabel:
	var ret := make(txt, ttip)
	ret.color_override = str(col)
	return ret
static func make_col(txt: String, col: _AP._ComplexColor, ttip := "") -> _ConsoleLabel:
	if col == null:
		return make(txt, ttip)
	if col.rich != null:
		return make_rich(txt, col.rich, ttip)
	if col.special != null:
		return make_special(txt, col.special, ttip)
	return make_custom(txt, col.plain, ttip)
func set_color(col: _AP._ComplexColor) -> void:
	color_override = ""
	if col.rich:
		rich_color = col.rich
	elif col.special:
		rich_color = _AP.special_to_rich_color(col.special)
	else:
		color_override = str(col.plain)

static func make_text(txt: String, ttip := "", col := _AP._ComplexColor.as_nil()) -> _ConsoleLabel:
	return make_col(txt, col, ttip)
static func make_c_text(txt: String, ttip := "", col := _AP._ComplexColor.as_nil()) -> _ConsoleLabel:
	var part := make_text(txt, ttip, col)
	part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return part
static func make_location(id: int, data: _DataCache) -> _ConsoleLabel:
	return make_text(data.get_loc_name(id), "", _AP._ComplexColor.as_special(_AP.SPECIAL_COLOR.LOCATION))
static func make_item(id: int, flags: int, data: _DataCache) -> _ConsoleLabel:
	var ttip = "Type: %s" % _AP.get_item_classification(flags)
	var color := _AP._ComplexColor.as_special(_AP.get_item_class_color(flags))
	return make_text(data.get_item_name(id), ttip, color)

static func make_player(id: int) -> _ConsoleLabel:
	var archipelago := _AP.get_inst()
	var player: _NetworkPlayer = archipelago.conn.get_player(id)
	var ttip = "Game: %s" % archipelago.conn.get_slot(id).game
	if not player.alias.is_empty():
		ttip += "\nSlot: %s" % player.name
	var color := (_AP.SPECIAL_COLOR.OWN_PLAYER if id == archipelago.conn.player_id else
		_AP.SPECIAL_COLOR.ANY_PLAYER)
	return make_text(player.name, ttip, _AP._ComplexColor.as_special(color))

var __theme_changing: bool = false
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and not __theme_changing:
		__theme_changing = true
		remove_theme_font_override("font")
		var console_label_fonts: _FontStorage = Engine.get_singleton(&"GodotAPGlobal").dict.get(&"console_label_fonts") \
			if not Engine.is_editor_hint() else _FontStorage.new(get_theme_font(&"font", &"Console_Label"))
		if console_label_fonts and (bold or italic):
			add_theme_font_override("font", console_label_fonts.get_font(bold, italic))
		refresh_color()
		refresh_size()
		__theme_changing = false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			clicked.emit(event.button_index)
			accept_event()

func centered() -> _ConsoleLabel:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return self

var _parent_global_rect: Rect2
func handle_sizing(parent: Control) -> void:
	_parent_global_rect = parent.get_global_rect()
	if parent is HFlowContainer:
		wrapping = false
	refresh_size()

func make_dupe() -> _ConsoleLabel:
	var dupe: _ConsoleLabel = duplicate()
	dupe.text = ""
	dupe.rich_color = rich_color
	dupe.bold = bold
	dupe.italic = italic
	dupe.wrapping = wrapping
	return dupe
