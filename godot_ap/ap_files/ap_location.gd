## A multiworld location.

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _APLocation := _AP._APLocation
const _NetworkHint := _AP._NetworkHint

## The location's ID.
var id: int
## The location's name.
var name: String
## Priority of the location as given by a hint.
var hint_status: _NetworkHint.STATUS


## Static factory method.
static func make(locid: int) -> _APLocation:
	var ret := _APLocation.new()
	ret.id = locid
	ret.name = _AP.archipelago.conn.get_gamedata_for_player().get_loc_name(locid)
	return ret


## Create empty and invalid location.
static func nil() -> _APLocation:
	var ret := _APLocation.new()
	ret.id = -9999
	ret.name = "INVALID"
	ret.hint_status = _NetworkHint.STATUS.UNSPECIFIED
	return ret


func _to_string() -> String:
	return "LOCATION(%d '%s',Hint '%s')" % [id, name, _NetworkHint.status_names[hint_status]]
