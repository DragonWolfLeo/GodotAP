extends Node
## Opens the Archipelago windowed console.
## This would be a good starting starting point for a mod init script.

# Migrate global classes
const AP := preload("res://godot_ap/autoloads/archipelago.gd")
const APCredentials := AP.APCredentials
const Version := AP.Version

@export var archipelago_scene: PackedScene = load("%s/autoloads/archipelago.tscn" % AP.get_folder_base())

func _enter_tree():
	setup.call_deferred()

func setup():
	if AP.archipelago and AP.archipelago.output_console:
		AP.archipelago.close_console()

	# Create Archipelago scene
	if not AP.archipelago:
		AP.archipelago = archipelago_scene.instantiate()
		get_tree().root.add_child(AP.archipelago)

	if OS.is_debug_build():
		AP.archipelago.cmd_manager.debug_hidden = false

	AP.archipelago.AP_CLIENT_VERSION = Version.val(0,1,0) # GodotAP CommonClient version
	AP.log(AP.archipelago.AP_CLIENT_VERSION)
	AP.archipelago.set_tags(["TextOnly"])
	AP.archipelago.AP_ITEM_HANDLING = AP.ItemHandling.ALL
	AP.archipelago.creds_updated.connect(save_connection)
	load_connection()
	# Open the windowed console
	AP.archipelago.open_console()

func load_connection():
	var conn_info_file: FileAccess = FileAccess.open("user://ap/connection.dat", FileAccess.READ)
	if not conn_info_file: return
	var ip = conn_info_file.get_line()
	var port = conn_info_file.get_line()
	var slot = conn_info_file.get_line()
	AP.archipelago.creds.update(ip, port, slot, "")
	conn_info_file.close()
func save_connection(creds: APCredentials):
	DirAccess.make_dir_recursive_absolute("user://ap/")
	var conn_info_file: FileAccess = FileAccess.open("user://ap/connection.dat", FileAccess.WRITE)
	if not conn_info_file: return
	conn_info_file.store_line(creds.ip)
	conn_info_file.store_line(creds.port)
	conn_info_file.store_line(creds.slot)
	conn_info_file.close()
