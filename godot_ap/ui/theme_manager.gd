extends MarginContainer

# Migrate global classes
const AP := preload("res://godot_ap/autoloads/archipelago.gd")
static var Archipelago: AP:
	get: return AP.Archipelago
const ConsoleWindowContainer := AP.ConsoleWindowContainer
const ThemeBox := AP.ThemeBox

signal update_theme(new_theme: Theme)

@export var themes: Array[ThemeBox]
@export var default_theme: ThemeBox

func _ready():
	for themebox in themes:
		themebox.set_theme.connect(set_console_theme)
		themebox.set_pressed_no_signal(themebox.target_theme_path == Archipelago.config.window_theme_path)
	if Archipelago.config.window_theme_path.is_empty():
		default_theme.set_pressed(true)
	refresh_console_theme.call_deferred()

func set_console_theme(path: String) -> void:
	if path.is_empty(): return
	var theme_res := load(path) as Theme
	if not theme_res: return
	if Archipelago.output_console_container:
		var p: Node = Archipelago.output_console_container
		while p and not p is ConsoleWindowContainer:
			p = p.get_parent()
		if p is ConsoleWindowContainer:
			if p.parent_window:
				p.parent_window.theme = theme_res
	elif Archipelago.output_console:
		Archipelago.output_console.theme = theme_res
	Archipelago.config.window_theme_path = path
	update_theme.emit(theme_res)

func refresh_console_theme() -> void:
	set_console_theme(Archipelago.config.window_theme_path)
