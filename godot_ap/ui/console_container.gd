@tool extends VBoxContainer

# Migrate global classes
const AP := preload("res://godot_ap/autoloads/archipelago.gd")
const BaseConsole := AP.BaseConsole
const TypingBar := AP.TypingBar

@export_group("Nodes")
@export var console_cont: Container
@export var console: BaseConsole
@export var typing_bar: TypingBar
@export var margin: MarginContainer
