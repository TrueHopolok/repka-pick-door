extends Control


const LOBBY_SCENE_PATH: String = 'res://lobby/lobby.tscn'

@onready var _join_button: Button = $VBoxContainer/Join
@onready var _host_button: Button = $VBoxContainer/Host
@onready var _ip_address: LineEdit = $VBoxContainer/HBoxContainer/IP
@onready var _error_text: Label = $VBoxContainer/Error

var _error_tween: Tween
var _conn_data: PackedStringArray


func _ready() -> void:
	_join_button.pressed.connect(_join_lobby)
	_host_button.pressed.connect(_host_lobby)


func _show_error(error_text: String) -> void:
	_error_text.text = 'ERROR: ' + error_text
	_error_text.modulate = Color(1, 0, 0, 1)
	if is_instance_valid(_error_tween) && _error_tween.is_running():
		_error_tween.kill()
	_error_tween = create_tween()
	_error_tween.tween_property(_error_text, ^'modulate', Color(1, 0, 0, 0), 1.5)


func _validate_conn_data() -> Variant:
	_conn_data = _ip_address.text.split(':', true, 3)
	if len(_conn_data) != 2:
		return 'too many semicolomns'
	if !_conn_data[0].is_valid_ip_address():
		return 'invalid ip address'
	if !_conn_data[1].is_valid_int():
		return 'invalid port'
	return null



func _join_lobby() -> void:
	var str_err: Variant = _validate_conn_data()
	if str_err:
		_show_error(str_err)
		return
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(_conn_data[0], int(_conn_data[1]))
	if err != Error.OK:
		_show_error(error_string(err))
		return
	multiplayer.multiplayer_peer = peer
	get_tree().change_scene_to_file(LOBBY_SCENE_PATH)


func _host_lobby() -> void:
	var str_err: Variant = _validate_conn_data()
	if str_err:
		_show_error(str_err)
		return
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(int(_conn_data[1]))
	if err != Error.OK:
		_show_error(error_string(err))
		return
	multiplayer.multiplayer_peer = peer
	get_tree().change_scene_to_file(LOBBY_SCENE_PATH)
