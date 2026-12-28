extends MarginContainer

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _ConsoleWindowContainer := _AP._ConsoleWindowContainer
const _ThemeBox := _AP._ThemeBox

signal update_theme(new_theme: Theme)

var themes: Array[_ThemeBox] = []
@export var default_theme: _ThemeBox

func _ready():
	themes.assign(_find_themes(self))
	for themebox in themes:
		themebox.set_theme.connect(set_console_theme)
		themebox.set_pressed_no_signal(themebox.target_theme_path == _AP.get_inst().config.window_theme_path)
	if _AP.get_inst().config.window_theme_path.is_empty():
		default_theme.set_pressed(true)
	refresh_console_theme.call_deferred()

func _find_themes(node: Node, acc: Array[_ThemeBox] = []) -> Array[_ThemeBox]:
	if node is _ThemeBox:
		acc.append(node)
	for child in node.get_children():
		_find_themes(child, acc)
	return acc

func set_console_theme(path: String) -> void:
	var archipelago := _AP.get_inst()
	if path.is_empty(): return
	var theme_res := load(path) as Theme
	if not theme_res: return
	if archipelago.output_console_container:
		var p: Node = archipelago.output_console_container
		while p and not p is _ConsoleWindowContainer:
			p = p.get_parent()
		if p is _ConsoleWindowContainer:
			if p.parent_window:
				p.parent_window.theme = theme_res
	elif archipelago.output_console:
		archipelago.output_console.theme = theme_res
	archipelago.config.window_theme_path = path
	update_theme.emit(theme_res)

func refresh_console_theme() -> void:
	set_console_theme(_AP.get_inst().config.window_theme_path)
