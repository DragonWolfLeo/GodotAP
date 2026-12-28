## Data representing a connection to the Archipelago server.
##
## Each new connection will be sent via the [signal _AP.get_inst().connected] signal.
## As each connection is a new object, any connections to signals of this class will automatically 
## be cleaned up upon disconnecting.

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _APLocation := _AP._APLocation
const _DataCache := _AP._DataCache
const _NetworkHint := _AP._NetworkHint
const _NetworkItem := _AP._NetworkItem
const _NetworkPlayer := _AP._NetworkPlayer
const _NetworkSlot := _AP._NetworkSlot
const _Version := _AP._Version

# Variables / data
## The server's Archipelago version.
var serv_version: _Version 
## The generator's Archipelago version.
var gen_version: _Version 
## The [code]seed_name[/code] received from the server.
var seed_name: String 
## The ID of your player.
var player_id: int 
## The ID of your team.
var team_id: int 
## The [code]slot_data[/code] from the server.
var slot_data: Dictionary = {}
## The players in this Multiworld.
var players: Array[_NetworkPlayer] = []
## The slots in this Multiworld.
var slots: Array[_NetworkSlot] = []
## The checked status of the locations for this slot, by location ID.
var slot_locations: Dictionary = {}
## The NetworkItems received from the server, in index order.
var received_items: Array[_NetworkItem] = []
## The hints for this slot.
var hints: Array[_NetworkHint] = [] :
	get:
		if not _hint_listening:
			_AP.warn("""Tried to access hint information, but the client isn't listening for hints from the server!
			Call 'set_hint_notify()' or 'install_hint_listenter()' first!""")
		return hints

## All locations, by ID.
var locations: Dictionary = {}
## All locations, by name.
var locs_by_name: Dictionary = {}


func _received_index(index: int) -> bool:
	return received_items.size() > index and received_items[index] != null


func _to_string():
	return "AP_CONN(SERV_%s, GEN_%s, SEED:%s, PLYR %d, TEAM %d, SLOT_DATA %s)" % \
			[serv_version, gen_version, seed_name, player_id, team_id, slot_data]


# TODO: Handle teams
## Returns the player for the given ID (or the current slot).
func get_player(id: int = -1) -> _NetworkPlayer:
	if id < 0:
		return players[player_id - 1]
	return players[id - 1]


# TODO: Handle teams
## Returns the slot for the given ID (or the current slot).
func get_slot(id: int = -1) -> _NetworkSlot:
	if id < 0:
		return slots[player_id - 1]
	return slots[id - 1]
	
	
## Returns a player's name for the given ID (or the current slot).
## If [param alias] is [code]false[/code], will return the slot name regardless of alias.
func get_player_name(plyr_id: int = -1, alias := true) -> String:
	var name = get_player(plyr_id).get_name(alias)
	if name.is_empty():
		name = "Player %d" % plyr_id
	return name
	
	
## Returns the game name for the given player ID (or the current slot).
func get_game_for_player(plyr_id: int = -1) -> String:
	return get_slot(plyr_id).game
	
	
## Returns the DataCache for the given player ID (or the current slot).
func get_gamedata_for_player(plyr_id: int = -1) -> _DataCache:
	return _AP.get_datacache(get_game_for_player(plyr_id))


## Returns the APLocation (name + ID + current hint status) for the given location ID.
func get_location(locid: int) -> _APLocation:
	return locations.get(locid, _APLocation.nil())
	
	
## Returns the APLocation (name + ID + current hint status) for the given location name.
func get_loc_by_name(loc_name: String) -> _APLocation:
	return locs_by_name.get(loc_name, _APLocation.nil())


# Loads (or reloads) all locations from the datapackage.
func _load_locations() -> void:
	locations.clear()
	locs_by_name.clear()
	assert(_AP.get_inst()._datapack_pending.is_empty()) # should never be called before datapacks are loaded...
	for locid in _AP.get_inst().location_list():
		var loc := _APLocation.make(locid)
		locations[locid] = loc
		locs_by_name[loc.name] = loc


# Incoming server packets
## Emitted when a [code]Bounce[/code] packet is received.
@warning_ignore("unused_signal")
signal bounce(json: Dictionary)
## Emitted when a [code]Bounce[/code] packet of type [code]DeathLink[/code] is received.
## Sent after [signal bounce].
@warning_ignore("unused_signal")
signal deathlink(source: String, cause: String, json: Dictionary)
## Emitted when a [code]Bounce[/code] packet of type [code]TrapLink[/code] is received. Sent after 
## [signal bounce].
## [param trap_name] will be the trap name AFTER resolving the received name through 
## [member _AP.TRAP_LINK_ALIASES].
@warning_ignore("unused_signal")
signal traplink(source: String, trap_name: String, json: Dictionary)
## Emitted when a [code]SetReply[/code] packet is received.
signal setreply(json: Dictionary)
## Emitted when a [code]RoomUpdate[/code] packet is received.
@warning_ignore("unused_signal")
signal roomupdate(json: Dictionary)
## Emitted for each item received.
@warning_ignore("unused_signal")
signal obtained_item(item: _NetworkItem)
## Emitted for each item [i]packet[/i] received, after [signal obtained_item]
## is emitted for each individual item.
@warning_ignore("unused_signal")
signal obtained_items(items: Array[_NetworkItem])
## Emitted when the server re-sends ALL obtained items, after
## [signal obtained_items] fires.
@warning_ignore("unused_signal")
signal refresh_items(items: Array[_NetworkItem])
## Used as part of the [method set_hint_notify] / [method install_hint_listener] functions.
## Use [method set_hint_notify] instead of connecting to this signal directly.
signal _on_hint_update(hints: Array[_NetworkHint])
## Emitted when a scout packet containing ALL locations is received (see [method force_scout_all]).
signal all_scout_cached

# Outgoing server packets
var _notified_keys: Dictionary = {}
var _hint_listening: bool = false


## Tell the server to send us information about the hints for this slot.
func install_hint_listener() -> void:
	if _hint_listening:
		return
	_hint_listening = true
	var hint_str := "_read_hints_%d_%d" % [team_id, player_id]
	set_notify(hint_str, _load_hints_from_json)
	retrieve(hint_str, _load_hints_from_json)


func _load_hints_from_json(new_hints: Array) -> void:
	hints = []
	for json in new_hints:
		hints.append(_NetworkHint.from(json))
	hints.make_read_only()
	_on_hint_update.emit(hints)


## Connects the [Callable] [param proc] to be called every time hints are updated for this client.
## [br][br]
## Calls [param proc] if hints are already loaded. Otherwise requests all hints
## from the server, which will trigger an update.
## [br][br]
## [param proc] must accept an [Array] of [NetworkHint]s as its first parameter, and
## need no other parameters. Any returned values will be ignored.
func set_hint_notify(proc: Callable) -> void:
	_on_hint_update.connect(proc)
	if _hint_listening: 
		proc.call(hints)
	else: 
		install_hint_listener()


## Sends a [code]SetNotify[/code] packet, and connects [param proc] to be called every time the 
## specified [param key] is updated on the server.
## [br][br]
## [param proc] must accept a value of type [Variant] as its first parameter, and need no other
## parameters. Any returned values will be ignored.
func set_notify(key: String, proc: Callable) -> void:
	if not _notified_keys.has(key):
		_AP.get_inst().send_command("SetNotify", { "keys": [key] })
		_notified_keys[key] = true
	setreply.connect(func(json):
		if json["key"] == key:
			proc.call(json.get("value")))

# Queue of keys to retrieve values of from the server.
var _retrieve_queue: Dictionary = {}


## Sends a [code]Get[/code] packet, and connects [param proc] to be called once when the result is 
## retrieved.
## [br][br]
## [param proc] must accept a value of type [Variant] as its first paremeter, and need no other
## parameters. Any returned values will be ignored.
func retrieve(key: String, proc: Callable) -> void:
	_AP.get_inst().send_command("Get", { "keys": [key] })
	if not _retrieve_queue.has(key):
		_retrieve_queue[key] = [proc]
	else: _retrieve_queue[key].append(proc)
	
	
func _on_retrieve(json: Dictionary) -> void:
	var vals: Dictionary = json.get("keys", {})
	for key in vals.keys():
		for proc in _retrieve_queue.get(key, []):
			proc.call(vals[key])
		_retrieve_queue[key] = []


## Sends an [code]UpdateHint[/code] packet, updating the status of an existing hint
## The hint is identified by [param loc], [param plyr], which are the IDs for the location it is for
## and the player who needs to find it respectively.
func update_hint(loc: int, plyr: int, status: _NetworkHint.STATUS) -> void:
	_AP.get_inst().send_command("UpdateHint", { "location": loc, "player": plyr, "status": status })


var _scout_cache: Dictionary = {}
var _scout_queue: Dictionary = {}


## Sends a [code]LocationScouts[/code] packet, and connects [param proc]
## to be called with the returned information.
## If the location has already been scouted this session, returns the cached info.
## [br][br]
## [param proc] must accpet a value of [_NetworkItem] as its first parameter, and need no other
## parameters. Any returned values will be ignored.
func scout(location: int, create_as_hint: int, proc: Callable) -> void:
	var item: _NetworkItem = _scout_cache.get(location)
	if create_as_hint or not item is _NetworkItem: # Always send if `create_as_hint`!
		_AP.get_inst().send_command("LocationScouts",
				{ "locations": [location], "create_as_hint": create_as_hint })
	if not proc is Callable:
		return
	if item:
		proc.call(item)
	else:
		if not _scout_queue.has(location):
			_scout_queue[location] = [proc]
		else: _scout_queue[location].append(proc)
		
		
func _on_locinfo(json: Dictionary) -> void:
	var locs = json.get("locations", [])
	for loc in locs:
		var locid = loc["location"] as int
		_scout_cache[locid] = _NetworkItem.from(loc, false)
		for proc in _scout_queue.get(locid, []):
			proc.call(_scout_cache[locid])
		_scout_queue.erase(locid)
	if locs.size() == slot_locations.size():
		all_scout_cached.emit()
		
		
## Scouts every location into the local cache.
func force_scout_all() -> void: 
	_AP.get_inst().send_command("LocationScouts",
			{ "locations": slot_locations.keys(), "create_as_hint": 0 })


## Sends a [code]Bounce[/code] packet with the provided parameters.
func send_bounce(
	data: Dictionary,
	target_games: Array[String],
	target_slots: Array[int],
	target_tags: Array[String]
) -> void:
	var cmd: Dictionary = {}
	if target_games:
		cmd["games"] = target_games
	if target_slots:
		cmd["slots"] = target_slots
	if target_tags:
		cmd["tags"] = target_tags
	if cmd.is_empty():
		return
	cmd.merge(data)
	_AP.get_inst().send_command("Bounce", cmd)


## Sends a [code]Bounce[/code] packet designed for the DeathLink feature
## Requires DeathLink being enabled, see [method _AP.set_deathlink]
## Only players in the same DeathLink group will be killed, see
## [member _AP.deathlink_group].
func send_deathlink(cause: String = ""):
	var archipelago := _AP.get_inst()
	if not archipelago.is_deathlink():
		_AP.log_print("Tried to send DeathLink while DeathLink is not enabled!")
		return
	var cmd: Dictionary = {"data": {}}
	if not cause.is_empty():
		cmd["data"]["cause"] = cause
	cmd["data"]["source"] = get_player_name(-1, false)
	archipelago.last_sent_deathlink_time = Time.get_unix_time_from_system()
	cmd["data"]["time"] = archipelago.last_sent_deathlink_time
	send_bounce(cmd, [], [], [archipelago.get_deathlink_tag()])


## Sends a [code]Bounce[/code] packet designed for the TrapLink feature
## Requires TrapLink being enabled, see [method _AP.set_traplink].
func send_traplink(trap_name: String):
	var archipelago := _AP.get_inst()
	if not archipelago.is_traplink():
		_AP.log_print("Tried to send TrapLink while TrapLink is not enabled!")
		return
	if trap_name.is_empty():
		_AP.log_print("Tried to send TrapLink without a trap name!")
		return
	var cmd: Dictionary = {"data": {}}
	cmd["data"]["trap_name"] = trap_name
	cmd["data"]["source"] = get_player_name(-1, false)
	archipelago.last_sent_traplink_time = Time.get_unix_time_from_system()
	cmd["data"]["time"] = archipelago.last_sent_traplink_time
	send_bounce(cmd, [], [], [archipelago.get_traplink_tag()])
