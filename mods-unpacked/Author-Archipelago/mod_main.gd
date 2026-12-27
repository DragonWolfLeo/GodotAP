extends Node
## Opens the Archipelago windowed console.
## This would be a good starting starting point for a mod init script.

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _APCredentials := _AP._APCredentials

@export var archipelago_scene: PackedScene = load("%s/autoloads/archipelago.tscn" % _AP.get_folder_base())

func _enter_tree():
	setup.call_deferred()

func setup():
	if _AP.archipelago and _AP.archipelago.output_console:
		_AP.archipelago.close_console()

	# Create Archipelago scene
	if not _AP.archipelago:
		_AP.archipelago = archipelago_scene.instantiate()
		get_tree().root.add_child(_AP.archipelago)

	if OS.is_debug_build():
		_AP.archipelago.cmd_manager.debug_hidden = false

	_AP.log_print(_AP.archipelago.AP_CLIENT_VERSION)
	if _AP.archipelago.AP_GAME_NAME.is_empty():
		_AP.archipelago.set_tags(["TextOnly"])
	_AP.archipelago.creds_updated.connect(save_connection)
	load_connection()

	# Allow console window to be separate from game
	# IMPORTANT: This may potentially interfere with the game you're modding. Remove this line if it causes problems.
	get_window().gui_embed_subwindows = false

	# Open the windowed console
	_AP.archipelago.open_console()

func load_connection():
	var conn_info_file: FileAccess = FileAccess.open("user://ap/connection.dat", FileAccess.READ)
	if not conn_info_file: return
	var ip = conn_info_file.get_line()
	var port = conn_info_file.get_line()
	var slot = conn_info_file.get_line()
	_AP.archipelago.creds.update(ip, port, slot, "")
	conn_info_file.close()
func save_connection(creds: _APCredentials):
	DirAccess.make_dir_recursive_absolute("user://ap/")
	var conn_info_file: FileAccess = FileAccess.open("user://ap/connection.dat", FileAccess.WRITE)
	if not conn_info_file: return
	conn_info_file.store_line(creds.ip)
	conn_info_file.store_line(creds.port)
	conn_info_file.store_line(creds.slot)
	conn_info_file.close()
