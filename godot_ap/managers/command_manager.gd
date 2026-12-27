## Manages available commands for an archipelago session

# Migrate global classes
const _AP := preload("res://godot_ap/autoloads/archipelago.gd")
const _BaseConsole := _AP._BaseConsole
const _CommandManager := _AP._CommandManager
const _ConsoleCommand := _AP._ConsoleCommand

## Emits a signal when [member debug_hidden] is changed.
signal debug_toggled(disabled: bool)

# The commands currently available to use.
var _commands: Array[_ConsoleCommand]

# Commands currently available to use, indexed by name.
var _commands_by_name: Dictionary[String, _ConsoleCommand]

## Controls if debug commands should be hidden.
## Cannot be modified in non-debug builds.
var debug_hidden := true :
	set(val):
		if not OS.is_debug_build():
			return
		if debug_hidden == val:
			return
		debug_hidden = val
		debug_toggled.emit()

## Contains an array of [Callable]s to be called when no [_ConsoleCommand] is registered for a
## submitted command message.
## [br][br]
## Elements should take a [_CommandManager] for the first parameter and a [String] for the second.
## Returned values will be ignored.
var default_procs: Array[Callable] 

## The console to output to.
var console: _BaseConsole = null


## Reset the command manager. Clears registered commands, [member default_procs], and sets
## [member debug_hidden] to [code]true[/code].
func reset() -> void:
	_commands.clear()
	_commands_by_name.clear()
	debug_hidden = true
	default_procs.clear()
	#does NOT clear console reference


## Returns [code]true[/code] if debug commands are being hidden, and false if they aren't.
func debug_disabled() -> bool:
	return debug_hidden


## Get the autofilled arguments for a command message, up to the number of arguments specified in
## [param capacity]. If [param capacity] is [code]0[/code], all available autofilled arguments will
## be returned.
func autofill(msg: String, capacity := 5) -> Array[String]:
	if msg.is_empty():
		return []
	var split_msg := msg.split(" ", true, 1)
	var cmd: _ConsoleCommand = _commands_by_name.get(split_msg[0])
	var ret: Array[String] = []

	if cmd and not cmd.is_disabled() and cmd.autofill_proc:
		ret.assign(cmd.autofill_proc.call(msg))
	elif split_msg.size() < 2:
		for iter_cmd in _commands:
			if iter_cmd.is_disabled():
				continue
			elif debug_hidden and iter_cmd.is_debug():
				continue
			elif iter_cmd.text.begins_with(msg.to_lower()):
				ret.append(iter_cmd.text+" ")
				
	if capacity > 0 and ret.size() > capacity:
		ret.resize(capacity)

	return ret


## Register a [_ConsoleCommand].
func register_command(cmd: _ConsoleCommand) -> void:
	cmd.text = cmd.text.to_lower() # Enforce all-lower for insensitive comparisons
	_commands.append(cmd)
	_commands_by_name[cmd.text] = cmd
	if cmd.is_debug() and not cmd.text == "/debug":
		cmd.disabled_procs.append(debug_disabled)


## Register a [Callable] to be used when no [_ConsoleCommand] is found for a given command.
## See also [member default_procs].
## [br][br]
## [param proc] should take a [_CommandManager] for the first parameter and a [String] for the second.
## The second parameter will contain the message to be handled.
func register_default(proc: Callable) -> void:
	default_procs.append(proc)


## Call the command for a given non-empty message. If none is found, the message is passed to all
## registered [Callable]s in [member default_procs].
func call_cmd(msg: String) -> void:
	if msg.is_empty():
		return
	var cmd := get_command(msg.split(" ", true, 1)[0])
	if cmd and cmd.call_proc:
		if cmd.is_disabled():
			console.writer.add_text("Command '%s' is disabled!" % cmd.text, "",
					_AP._ComplexColor.as_special(_AP.SPECIAL_COLOR.UI_MESSAGE))
		else:
			cmd.call_proc.call(self, cmd, msg)
	else:
		for proc in default_procs:
			proc.call(self, msg)


## Get the registered [_ConsoleCommand]s.
## [br][br]
## [b]Do not mutate the returned array[/b]
func get_commands() -> Array[_ConsoleCommand]: # don't mutate the return
	return _commands


## Get the [_ConsoleCommand] registered to [param cmdname].
func get_command(cmdname: String) -> _ConsoleCommand:
	return _commands_by_name.get(cmdname.to_lower())


# Check if [param cmd] is enabled.
static func _cmd_is_enabled(cmd: _ConsoleCommand) -> bool:
	return not cmd.is_disabled()

# Check if [param cmd] is debug-only.
static func _cmd_is_debug(cmd: _ConsoleCommand) -> bool:
	return cmd.is_debug()


## Get an array of all the enabled commands.
func get_enabled_commands() -> Array[_ConsoleCommand]:
	return _commands.filter(_CommandManager._cmd_is_enabled)


## Get an array of all the debug-only commands.
func get_debug_commands() -> Array[_ConsoleCommand]:
	return _commands.filter(_CommandManager._cmd_is_debug)


## Set up the basic [_ConsoleCommand]s that will always be available.
## [br][br]
## Currently this sets up [code]/help[/code] for displaying available commands, [code]/cls[/code] 
## for clearing the console, and [code]/clr_hist[/code] for clearing the command history.
func setup_basic_commands() -> void:
	register_command(_ConsoleCommand.new("/help")
		.add_help("", "Displays all currently available commands")
		.set_call(func(mgr: _CommandManager, _cmd: _ConsoleCommand, _msg: String):
			var writer = mgr.console.writer
			writer.add_header_spacing()
			var folder_writer = writer.add_foldable_container("[ COMMAND HELP ]",
				"Commands shown may vary based on various conditions, such as if you are" +
				" connected to an Archipelago server or not.",
				_AP._ComplexColor.as_special(_AP.SPECIAL_COLOR.UI_MESSAGE))
			folder_writer.add_header_spacing()
			for cmd in mgr.get_commands().filter(func(cmd):
					return not (cmd.is_disabled() or cmd.is_debug())):
				cmd.output_helptext(mgr.console, folder_writer.target)
			
			mgr.console.writer.add_header_spacing()
			folder_writer.target.fold(false)))
	
	register_command(_ConsoleCommand.new("/cls")
		.add_help("", "Clears the console")
		.set_call(func(mgr: _CommandManager, _cmd: _ConsoleCommand, _msg: String):
			mgr.console.clear()))
	
	register_command(_ConsoleCommand.new("/clr_hist")
		.add_help("", "Clears the command history")
		.set_call(func(_mgr: _CommandManager, _cmd: _ConsoleCommand, _msg: String):
			_AP.archipelago.output_console_container.typing_bar.history_clear()))


## Set up the [_ConsoleCommand]s that will only be available when debug mode is enabled.
## [br][br]
## If [method OS.is_debug_build] returns false, no commands will be set up.
func setup_debug_commands() -> void:
	if not OS.is_debug_build():
		return

	register_command(_ConsoleCommand.new("/db_help").debug()
		.add_help("", "Displays this message")
		.set_call(func(mgr: _CommandManager, _cmd: _ConsoleCommand, _msg: String):
			mgr.console.writer.add_header_spacing()
			mgr.console.writer.add_text("Debug Help:", "",
					_AP._ComplexColor.as_special(_AP.SPECIAL_COLOR.UI_MESSAGE))
			for cmd in mgr.get_commands().filter(func(cmd):
				return not cmd.is_disabled() and cmd.is_debug()):
				cmd.output_helptext(mgr.console)
			mgr.console.writer.add_header_spacing()))
			
	register_command(_ConsoleCommand.new("/debug").debug()
		.set_call(func(mgr: _CommandManager, _cmd: _ConsoleCommand, _msg: String):
			debug_hidden = not debug_hidden
			mgr.console.writer.add_header_spacing()
			if debug_hidden:
				mgr.console.writer.add_text("Debug mode disabled", "",
						_AP._ComplexColor.as_special(_AP.SPECIAL_COLOR.UI_MESSAGE))
			else:
				mgr.console.writer.add_text(
						"Debug mode enabled. Use '/db_help' for debug commands.",
						"",
						_AP._ComplexColor.as_special(_AP.SPECIAL_COLOR.UI_MESSAGE))
			mgr.console.writer.add_header_spacing()))
