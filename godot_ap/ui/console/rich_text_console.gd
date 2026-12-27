@tool extends "res://godot_ap/ui/console/base_console.gd"

# Migrate global classes
const _ConsoleRichTextLabel := _AP._ConsoleRichTextLabel

## Number of lines to delete at a time
@export var old_line_delete_chunk_size:int = 100:
	set(val):
		if old_line_delete_chunk_size == val: return
		old_line_delete_chunk_size = max(1, val)

class _RichTextConsoleWriter extends _ConsoleWriter:
	var target_rich_text_label: _ConsoleRichTextLabel:
		get:
			if subtarget:
				return subtarget
			if target is _ConsoleRichTextLabel and is_instance_valid(target):
				return target
			return null
	var subtarget: _ConsoleRichTextLabel
	var automatically_create_rich_text_labels: bool = false
	var is_table: bool = false
	var _current_text_part: String
	var _current_console_rich_text_label: _ConsoleRichTextLabel

	## Make a new _ConsoleWriter attached to a console and a target. See `_BaseConsole.make_console_writer`.
	static func make(_console: _BaseConsole, _target: Control = null) -> _RichTextConsoleWriter:
		var part := _RichTextConsoleWriter.new()
		part.console = _console
		part.target = _target if _target else _console
		part.target_rich_text_label = _target if _target is _ConsoleRichTextLabel else null
		return part

	## Make another _ConsoleWriter as an instance of one.
	func make_another(_console: _BaseConsole, _target: Control = null) -> _ConsoleWriter:
		return _RichTextConsoleWriter.make(_console, _target)

	func _add_to_target(node: Control) -> Control:
		if is_table:
			node.queue_free()
			return null
		if target is _ConsoleRichTextLabel:
			# Don't add nodes directly to rich text label. 
			console.writer.add(node)
			return node
		if node is _ConsoleRichTextLabel:
			_current_console_rich_text_label = node
		else:
			_current_console_rich_text_label = null
		return super(node)

	## Print nothing into the console, clearing context of previously added parts.
	func add_nil() -> _ConsoleWriter:
		last_added = null
		return self
	
	## Print text into the console.
	func add_text(text: String, ttip := "", col := _AP._ComplexColor.NIL) -> _ConsoleWriter:
		_prepare_print()
		_current_text_part = text
		if target_rich_text_label:
			target_rich_text_label.add_part(text, ttip, col)
			return self
		return super(text, ttip, col)

	## Add text onto the last label if applicable, otherwise add new label
	func append_text(text: String) -> _ConsoleWriter:
		var old := _current_text_part
		add_text(text)
		_current_text_part = old + _current_text_part
		return self
		
	## Print location into the console
	func add_location(id: int, data: _DataCache) -> _ConsoleWriter:
		_prepare_print()
		if target_rich_text_label:
			_current_text_part = target_rich_text_label.add(_ConsoleRichTextLabel.make_location(id, data)).text
			return self
		return super(id, data)
	## Print item into the console
	func add_item(id: int, flags: int, data: _DataCache) -> _ConsoleWriter:
		_prepare_print()
		if target_rich_text_label:
			_current_text_part = target_rich_text_label.add(_ConsoleRichTextLabel.make_item(id, flags, data)).text
			return self
		return super(id, flags, data)
	## Print network item into the console
	func add_item_from_network_item(item: _NetworkItem) -> _ConsoleWriter:
		if item:
			return add_item(item.id, item.flags, item.dest_gamedata)
		return add_nil()
	## Print player into the console
	func add_player(id: int) -> _ConsoleWriter:
		_prepare_print()
		if target_rich_text_label:
			_current_text_part = target_rich_text_label.add_player(id).text
			return self
		return super(id)
	## Print player into the console
	func add_player_from_network_player(player: _NetworkPlayer) -> _ConsoleWriter:
		if player:
			return add_player(player.slot)
		return add_nil()

	## Add an empty line
	func add_blank() -> _ConsoleWriter:
		if is_table and target_rich_text_label:
			target_rich_text_label.add_line()
			return self
		return super()

	## Add foldable container into the console. Returns new _ConsoleWriter with container as the new target.
	func add_foldable_container(text: String, ttip := "", color := _AP._ComplexColor.NIL) -> _ConsoleWriter:
		return add_container(_ConsoleFoldableContainer.make(text, ttip, color))

	## Add rich text label as a container into the console. Returns new _ConsoleWriter with rich text label as the new target.
	func add_text_container() -> _ConsoleWriter:
		if _current_console_rich_text_label and is_instance_valid(_current_console_rich_text_label):
			_current_console_rich_text_label.add_line()
			return make_another(console, _current_console_rich_text_label)
		return add_container(_ConsoleRichTextLabel.make())

	## Add table into the console. Returns new _ConsoleWriter with container as the new target.
	func add_grid_container(columns: int, _separation: int = -1) -> _ConsoleWriter:
		var writer := add_text_container()
		if writer is _RichTextConsoleWriter:
			writer.is_table = true
			writer.target_rich_text_label.columns = columns
		return writer

	## Add vbox container into the console. Returns new _ConsoleWriter with container as the new target.
	func add_vbox_container() -> _ConsoleWriter:
		var writer := super()
		if writer is _RichTextConsoleWriter:
			writer.automatically_create_rich_text_labels = true
		return writer

	func _get_last_label_text() -> String:
		return _current_text_part
	
	func _finalize() -> void:
		if target_rich_text_label:
			target_rich_text_label.trim_lines()
			if not target_rich_text_label.finished.is_connected(console._on_new_message):
				target_rich_text_label.finished.connect(console._on_new_message.bind(target_rich_text_label), CONNECT_ONE_SHOT)

	func _prepare_print() -> void:
		if automatically_create_rich_text_labels:
			var writer := add_text_container()
			subtarget = writer.target
			_current_console_rich_text_label = subtarget
		if is_table and target_rich_text_label:
			target_rich_text_label.add_line()

## Create a console writer for a container, or the console itself if null.
func make_console_writer(target: Control = null) -> _ConsoleWriter:
	return _RichTextConsoleWriter.make(self, target)

func printjson_command(json: Dictionary) -> String:
	var s := super(json)
	limit_parts.call_deferred()
	return s

var _current_console_rich_text_label:_ConsoleRichTextLabel
func add(part: Control) -> Control:
	super(part)
	if not part: return
	if part is _ConsoleRichTextLabel:
		_current_console_rich_text_label = part
		# Return to console when trying to change focus
		var path: NodePath = part.get_path_to(self)
		part.focus_neighbor_bottom = path
		part.focus_neighbor_left = path
		part.focus_neighbor_right = path
		part.focus_neighbor_top = path
		part.focus_next = path
		part.focus_previous = path
	else:
		_current_console_rich_text_label = null
	return part

## Enforce the max part limit on both controls and individual lines in rich text label
func limit_parts() -> void:
	if max_parts > 0:
		# Remove excess elements
		var num_to_queue_free: int = -max_parts
		for node: Node in parts_cont.get_children():
			if node is _ConsoleRichTextLabel:
				num_to_queue_free += node.lines.size()
			else:
				num_to_queue_free += 1
		for node: Node in parts_cont.get_children():
			if num_to_queue_free <= 0:
				return
			if node is _ConsoleRichTextLabel:
				while num_to_queue_free > 0 and node.lines.size():
					node.remove_oldest_line(old_line_delete_chunk_size)
					num_to_queue_free -= old_line_delete_chunk_size
			else:
				node.queue_free()
				num_to_queue_free -= 1
