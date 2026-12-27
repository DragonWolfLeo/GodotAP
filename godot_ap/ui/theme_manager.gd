extends MarginContainer

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _ConsoleWindowContainer := _AP._ConsoleWindowContainer
const _ThemeBox := _AP._ThemeBox

signal update_theme(new_theme: Theme)

@export var themes: Array[_ThemeBox] = []
@export var default_theme: _ThemeBox

func _ready():
	for themebox in themes:
		themebox.set_theme.connect(set_console_theme)
		themebox.set_pressed_no_signal(themebox.target_theme_path == _AP.archipelago.config.window_theme_path)
	if _AP.archipelago.config.window_theme_path.is_empty():
		default_theme.set_pressed(true)
	refresh_console_theme.call_deferred()

func set_console_theme(path: String) -> void:
	if path.is_empty(): return
	var theme_res := load(path) as Theme
	if not theme_res: return
	if _AP.archipelago.output_console_container:
		var p: Node = _AP.archipelago.output_console_container
		while p and not p is _ConsoleWindowContainer:
			p = p.get_parent()
		if p is _ConsoleWindowContainer:
			if p.parent_window:
				p.parent_window.theme = theme_res
	elif _AP.archipelago.output_console:
		_AP.archipelago.output_console.theme = theme_res
	_AP.archipelago.config.window_theme_path = path
	update_theme.emit(theme_res)

func refresh_console_theme() -> void:
	set_console_theme(_AP.archipelago.config.window_theme_path)
