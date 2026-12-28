extends Node
## Save file manager.
##
## Manages saving information stored in [_SaveFile] instances to disk. If more information should be
## saved to disk, extend this class and override [method make_save_file] to return a subclass of
## [_SaveFile] with the desired extra information.

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _APSaveManager := _AP._APSaveManager
const _CommandManager := _AP._CommandManager
const _ConsoleCommand := _AP._ConsoleCommand
const _SaveFile := _AP._SaveFile

## Header for save files.
@export var SAVE_HEADER: String = "GodotAP_Save_File"

## Currently open save file.
var open_save: _SaveFile

## Index number of the currently open save file.
var open_save_ind := -1


## Create a new save file.
func make_save_file() -> _SaveFile: 
	return _SaveFile.new()


func _init() -> void:
	open_save = make_save_file()
	DirAccess.make_dir_recursive_absolute("user://saves/")


func _ready() -> void:
	var archipelago := _AP.get_inst()
	if OS.is_debug_build(): # Debug commands for forcibly saving/loading via console
		archipelago.cmd_manager.register_command(_ConsoleCommand.new("/save").debug()
			.add_help("[num]", "Saves the save file, optionally to a different-numbered slot. num >= 0.")
			.set_call(func(mgr: _CommandManager, cmd: _ConsoleCommand, msg: String):
				var command_args = msg.split(" ", true, 2)
				if command_args.size() == 1:
					save()
				elif (
						command_args.size() != 2 
						or not command_args[1].is_valid_int() 
						or int(command_args[1]) < 0
				):
						cmd.output_usage(mgr.console)
				else:
					write_save(int(command_args[1]))))
		
		archipelago.cmd_manager.register_command(_ConsoleCommand.new("/delsave").debug()
			.add_help("num", "Deletes the specified save file. num >= 0.")
			.set_call(func(mgr: _CommandManager, cmd: _ConsoleCommand, msg: String):
				var command_args = msg.split(" ", true, 2)
				if (
						command_args.size() != 2 
						or not command_args[1].is_valid_int() 
						or int(command_args[1]) < 0
				):
					cmd.output_usage(mgr.console)
				else:
					delete_save(int(command_args[1]))))
		
		archipelago.cmd_manager.register_command(_ConsoleCommand.new("/loadsave").debug()
			.add_help("num", "Loads the specified save file. num >= 0.")
			.set_call(func(mgr: _CommandManager, cmd: _ConsoleCommand, msg: String):
				var command_args = msg.split(" ", true, 2)
				if (
						command_args.size() != 2 
						or not command_args[1].is_valid_int() 
						or int(command_args[1]) < 0
				):
					cmd.output_usage(mgr.console)
				else:
					var is_conn: bool = archipelago.status != _AP.AP_STATUS.DISCONNECTED
					if is_conn:
						archipelago.ap_disconnect()
						while archipelago.status != _AP.AP_STATUS.DISCONNECTED:
							await archipelago.status_updated
					read_save(int(command_args[1]))
					if is_conn:
						archipelago.ap_reconnect_to_save()))


## Write save data to [_SaveFile] on disk at index [member open_save_ind].
func save() -> void:
	write_save(open_save_ind)


## Read save file at index [param ind] from disk. [param ind] must be nonnegative.
## Returns [code]true[/code] if read is successful. Save will be assigned to [member open_save] if
## successful.
func read_save(ind: int) -> bool:
	var archipelago := _AP.get_inst()
	if ind < 0:
		return false
	var file: FileAccess = FileAccess.open("user://saves/%d.dat" % ind, FileAccess.READ)
	if not file or file.get_pascal_string() != SAVE_HEADER:
		var f2 = FileAccess.open("user://saves/%d.dat" % ind, FileAccess.WRITE)
		if not f2:
			return false
		f2.close()
		open_save.clear()
	else:
		if not open_save.read(file):
			open_save.clear()
		file.close()
	open_save_ind = ind
	archipelago.creds = open_save.creds
	archipelago.aplock = open_save.aplock
	return true


## Write save file to save at index [param ind] on disk. [param ind] must be nonnegative.
## Returns [code]true[/code] if successful.
func write_save(ind: int) -> bool:
	if ind < 0:
		return false
	var file: FileAccess = FileAccess.open("user://saves/%d.dat" % ind, FileAccess.WRITE)
	file.store_pascal_string(SAVE_HEADER)
	open_save.write(file)
	file.close()
	return true


## Delete save file at index [param ind] from disk.
func delete_save(ind: int):
	DirAccess.remove_absolute("user://saves/%d.dat" % ind)
