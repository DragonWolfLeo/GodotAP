extends Node
## Opens the Archipelago windowed console.
## This would be a good starting starting point for a mod init script.

# Migrate global classes
const AP := preload("res://godot_ap/autoloads/archipelago.gd")
static var Archipelago: AP:
	get: return AP.Archipelago
const APCredentials := AP.APCredentials
const Version := AP.Version

@export var archipelago_scene: PackedScene = load("%s/autoloads/archipelago.tscn" % AP.get_folder_base())

func _enter_tree():
	setup.call_deferred()

func setup():
	if Archipelago and Archipelago.output_console:
		Archipelago.close_console()

	# Create Archipelago scene
	if not Archipelago:
		AP.Archipelago = archipelago_scene.instantiate()
		get_tree().root.add_child(AP.Archipelago)

	if OS.is_debug_build():
		Archipelago.cmd_manager.debug_hidden = false

	Archipelago.AP_CLIENT_VERSION = Version.val(0,1,0) # GodotAP CommonClient version
	AP.log(Archipelago.AP_CLIENT_VERSION)
	Archipelago.set_tags(["TextOnly"])
	Archipelago.AP_ITEM_HANDLING = Archipelago.ItemHandling.ALL
	Archipelago.creds_updated.connect(save_connection)
	load_connection()
	# Open the windowed console
	Archipelago.open_console()

func load_connection():
	var conn_info_file: FileAccess = FileAccess.open("user://ap/connection.dat", FileAccess.READ)
	if not conn_info_file: return
	var ip = conn_info_file.get_line()
	var port = conn_info_file.get_line()
	var slot = conn_info_file.get_line()
	Archipelago.creds.update(ip, port, slot, "")
	conn_info_file.close()
func save_connection(creds: APCredentials):
	DirAccess.make_dir_recursive_absolute("user://ap/")
	var conn_info_file: FileAccess = FileAccess.open("user://ap/connection.dat", FileAccess.WRITE)
	if not conn_info_file: return
	conn_info_file.store_line(creds.ip)
	conn_info_file.store_line(creds.port)
	conn_info_file.store_line(creds.slot)
	conn_info_file.close()
