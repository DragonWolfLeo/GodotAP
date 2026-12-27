## GodotAP connection & session save file.

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _APLock := _AP._APLock
const _APCredentials := _AP._APCredentials

## A room lock, preventing the save from connecting to the wrong room once locked.
var aplock: _APLock = _APLock.new()
## Room connection information.
var creds: _APCredentials = _APCredentials.new()


## Read save from file on disk. Returns [code]true[/code] if successful, [code]false[/code]
## otherwise.
func read(file: FileAccess) -> bool:
	if not aplock.read(file):
		return false
	if not creds.read(file):
		return false
	if file.get_error():
		return false
	return true


## Write save to file on disk. Returns [code]true[/code] if successful, [code]false[/code]
## otherwise.
func write(file: FileAccess) -> bool:
	if not aplock.write(file):
		return false
	if not creds.write(file):
		return false
	return true


## Clear currently loaded save information.
func clear() -> void:
	aplock = _APLock.new()
	creds = _APCredentials.new()
