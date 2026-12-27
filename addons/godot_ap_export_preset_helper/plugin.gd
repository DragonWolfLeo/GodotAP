@tool extends EditorPlugin

var PLUGIN_DIR: String:
	get: return get_script().get_path().get_base_dir()
var DEFAULT_PRESET: Dictionary: 
	get:
		return {
			name = "Mod (Export PCK/ZIP only)",
			platform = "Web",
			runnable = false,
			dedicated_server = false,
			custom_features = "",
			export_filter = "all_resources",
			include_filter = "*.json",
			exclude_filter = "%s/*,icon.svg" % PLUGIN_DIR.lstrip("res://"),
			encryption_include_filters = "",
			encryption_exclude_filters = "",
			encrypt_pck = false,
			encrypt_directory = false,
			script_encryption_key = "",
			script_export_mode = 0,
		}	

func _enter_tree() -> void:
	if !Engine.is_editor_hint():
		return

	# Create an export preset for Mod
	create_mod_export_preset()


func create_mod_export_preset() -> void:
	var config := ConfigFile.new()
	var err := config.load("res://export_presets.cfg")
	var preset_num: int = 0
	if err == OK:
		# Check if there's already a mod preset, and return if there is
		for preset in config.get_sections():
			if config.get_value(preset, "name", "") == DEFAULT_PRESET.get("name"):
				return
				
		# There wasn't one, so we'll find the next available slot
		while config.has_section("preset.%s" % preset_num):
			preset_num += 1
			
	# Write the default preset in the config
	var preset := "preset.%s" % preset_num
	for key in DEFAULT_PRESET:
		config.set_value(preset, key, DEFAULT_PRESET[key])
		
	config.set_value(preset+".options", "dummy", "")
	
	# Write the new export presets
	print("Created export preset for %s. You may need to reload to see it. (Project -> Reload Current Project)" % DEFAULT_PRESET.name)
	config.save("res://export_presets.cfg")
