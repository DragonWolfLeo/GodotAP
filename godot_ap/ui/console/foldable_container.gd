extends VBoxContainer

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _ConsoleFoldableContainer := _AP._ConsoleFoldableContainer
const _ConsoleLabel := _AP._ConsoleLabel

var label: _ConsoleLabel
var base_text: String = ""
var body: VBoxContainer
var tail: _ConsoleLabel
var cuddle_tail: bool
var folded: bool :
	set = fold, get = is_folded
var show_text: String = " (Show)"
var hide_text: String = " (Hide)"

func is_folded() -> bool:
	return not body.visible
func fold(val: bool) -> void:
	body.visible = not val
	queue_redraw()
	label.text = base_text + (show_text if val else hide_text)
	if tail and cuddle_tail:
		tail.visible = not val
		if val:
			label.text += " " + tail.text

func toggle_fold() -> void:
	fold(not folded)

func _init() -> void:
	add_theme_constant_override(&"separation", 4)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	label = _ConsoleLabel.make("")
	add_child(label)

	body = VBoxContainer.new()
	body.theme_type_variation = "Console_VBox"
	add_child(body)
	folded = true

	label.clicked.connect(toggle_fold.unbind(1))

func add(node: Control) -> Control:
	body.add_child(node)
	return node

func add_tail(text: String, cuddle: bool = true) -> _ConsoleLabel:
	tail = _ConsoleLabel.make(text)
	cuddle_tail = cuddle
	add_child(tail)
	return tail

static func make(text: String, ttip := "", color := _AP._ComplexColor.as_nil()) -> _ConsoleFoldableContainer:
	var ret := _ConsoleFoldableContainer.new()
	ret.label.set_content(text, ttip)
	ret.base_text = text
	if color != _AP._ComplexColor.as_nil():
		ret.label.set_color(color)
	return ret
