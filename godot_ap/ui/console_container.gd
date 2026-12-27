@tool extends VBoxContainer

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _BaseConsole := _AP._BaseConsole
const _TypingBar := _AP._TypingBar

@export_group("Nodes")
@export var console_cont: Container
@export var console: _BaseConsole
@export var typing_bar: _TypingBar
@export var margin: MarginContainer
