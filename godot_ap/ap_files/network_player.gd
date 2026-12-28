## A player in the multiworld.
##
## @tutorial(Archipelago Documentation): https://github.com/ArchipelagoMW/Archipelago/blob/main/docs/network%20protocol.md#networkplayer

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _ConsoleLabel := _AP._ConsoleLabel
const _NetworkPlayer := _AP._NetworkPlayer
const _NetworkSlot := _AP._NetworkSlot

## The ID of the team that the player is on.
var team: int
## The player's slot number.
var slot: int
## The player's alias.
var alias := ""
## The player's name.
var name : String


## Get the slot information for this player.
func get_slot() -> _NetworkSlot:
	return _AP.get_inst().conn.get_slot(slot)


## Get the player's name. If [param use_alias] is true the player's alias will be returned instead,
## if present.
func get_name(use_alias := true) -> String:
	var ret := ""
	if use_alias:
		ret = alias
	if ret.is_empty():
		ret = name
	return ret


## Deserialize player information from a [Dictionary].
static func from(json: Dictionary) -> _NetworkPlayer:
	if json["class"] != "NetworkPlayer":
		return null
	var v := _NetworkPlayer.new()
	v.team = json["team"]
	v.slot = json["slot"]
	v.name = json["name"]
	if json.has("alias"):
		v.alias = json["alias"]
		if v.alias == v.name:
			v.alias = ""
	return v


func _to_string():
	return "PLAYER(%s[%s],team %d,slot %d)" % [name, alias, team, slot]


## Create a label to display on a console.
func output() -> _ConsoleLabel:
	return _ConsoleLabel.make_player(slot)
