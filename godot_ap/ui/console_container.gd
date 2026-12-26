@tool extends VBoxContainer

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const BaseConsole := _AP.BaseConsole
const TypingBar := _AP.TypingBar

@export_group("Nodes")
@export var console_cont: Container
@export var console: BaseConsole
@export var typing_bar: TypingBar
@export var margin: MarginContainer
