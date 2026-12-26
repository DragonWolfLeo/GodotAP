extends GridContainer

# Migrate global classes
const AP := preload("res://godot_ap/autoloads/archipelago.gd")
const APCredentials := AP.APCredentials
const ConnectionInfo := AP.ConnectionInfo

@onready var ipbox: LineEdit = $IP_Box
@onready var portbox: LineEdit = $Port_Box
@onready var slotbox: LineEdit = $Slot_Box
@onready var pwdbox: LineEdit = $Pwd_Box
@onready var showpwd = $HBox/ShowPwd
@onready var errlbl: Label = $ErrorLabel

func _ready() -> void:
	AP.archipelago.creds_updated.connect(refresh_creds)
	refresh_creds(AP.archipelago.creds)
	AP.archipelago.connected.connect(func(_conn,_json): update_connection(true))
	AP.archipelago.disconnected.connect(func(): update_connection(false))
	pwdbox.secret = true
	showpwd.toggled.connect(_on_showpwd_toggled)
func refresh_creds(creds: APCredentials) -> void:
	ipbox.text = creds.ip
	portbox.text = creds.port
	slotbox.text = creds.slot
	pwdbox.text = creds.pwd

func update_connection(status: bool) -> void:
	ipbox.editable = not status
	portbox.editable = not status
	slotbox.editable = not status
	pwdbox.editable = not status
func try_connection() -> void:
	if AP.archipelago.is_not_connected():
		AP.archipelago.ap_connect(ipbox.text, portbox.text, slotbox.text, pwdbox.text)
		_connect_signals()

func kill_connection() -> void:
	AP.archipelago.ap_disconnect()

func _connect_signals() -> void:
	if not AP.archipelago.connected.is_connected(_on_connect_success):
		AP.archipelago.connected.connect(_on_connect_success)
	if not AP.archipelago.connectionrefused.is_connected(_on_connect_refused):
		AP.archipelago.connectionrefused.connect(_on_connect_refused)
func _disconnect_signals() -> void:
	AP.archipelago.connected.disconnect(_on_connect_success)
	AP.archipelago.connectionrefused.disconnect(_on_connect_refused)
func _on_connect_success(_conn: ConnectionInfo, _json: Dictionary) -> void:
	_disconnect_signals()
	errlbl.text = ""
func _on_connect_refused(_conn: ConnectionInfo, json: Dictionary) -> void:
	_disconnect_signals()
	errlbl.text = "ERROR: " + (", ".join(json.get("errors", ["Unknown"])))
func _on_showpwd_toggled(button_pressed):
	pwdbox.secret = not button_pressed
