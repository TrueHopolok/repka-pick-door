extends Control


const MAINMENU_SCENE_PATH: String = 'res://main_menu/main_menu.tscn'

@onready var _players_list: VBoxContainer = $Lobby/VBoxContainer/ColorRect/PlayersList
@onready var _your_role: Label = $Lobby/YourRole
@onready var _your_id: Label = $Lobby/YourId
@onready var _disconnect: Button = $Lobby/Disconnect
@onready var _start_game: Button = $Lobby/StartGame
@onready var _doors: GridContainer = $Doors
@onready var _elim_label: Label = $Elim
@onready var _winner_label: Label = $Winner
@onready var _status: Label = $Status
var _alive_players: Dictionary = {} # id: is_ready
var _players_count: int = 1


func _ready() -> void:
	if multiplayer.is_server():
		_your_role.text = 'You are HOST' # CLIENT text is by default
		add_player(1)
		multiplayer.peer_connected.connect(
			func (id: int) -> void:
				_players_count += 1
				_start_game.visible = _alive_players.size() == 0 && _players_count >= 2
				add_player.rpc(id)
				get_older.rpc_id(id)
		)
		multiplayer.peer_disconnected.connect(
			func (id: int) -> void:
				_players_count -= 1
				_start_game.visible = _alive_players.size() == 0 && _players_count >= 2
				rm_player.rpc(id)
				if _alive_players.has(id): stop_game()
		)
		_start_game.pressed.connect(start_game)
	else:
		multiplayer.server_disconnected.connect(
			func () -> void:
				Engine.get_main_loop().change_scene_to_file(MAINMENU_SCENE_PATH)
		)
	_disconnect.pressed.connect(
		func () -> void:
			multiplayer.multiplayer_peer.close()
			Engine.get_main_loop().change_scene_to_file(MAINMENU_SCENE_PATH)
	)
	_your_id.text = "Your id is: %d" % multiplayer.get_unique_id()


@rpc('authority', 'call_local', 'reliable')
func add_player(id : int) -> void:
	var L: Label = Label.new()
	L.text = str(id)
	_players_list.add_child(L)


@rpc('authority', 'call_remote', 'reliable')
func get_older() -> void:
	for id in multiplayer.get_peers():
		if id == multiplayer.get_unique_id(): continue
		add_player(id)


@rpc('authority', 'call_local', 'reliable')
func rm_player(id: int) -> void:
	for L in _players_list.get_children():
		if str(id) == L.text:
			_players_list.remove_child(L)
			break


func start_game() -> void:
	_start_game.visible = false
	_alive_players.clear()
	_alive_players[1] = false
	for id in multiplayer.get_peers():
		_alive_players[id] = false
	eliminated.rpc(0, true)
	winner.rpc(0, true)
	start_round()


func start_round() -> void:
	for id in _alive_players.keys():
		_alive_players[id] = false
	reset_board.rpc(_alive_players.size())


func stop_game() -> void:
	_alive_players.clear()
	_start_game.visible = _players_count >= 2
	stop_status.rpc()
	clear_board.rpc()


@rpc('authority', 'call_local', 'reliable')
func eliminated(id: int, reset: bool = false) -> void:
	_elim_label.text = "Last eliminated: ???" if reset else "Last eliminated: %d" % id 
	if reset:
		_status.text = "Status: PLAYING"
	elif id == multiplayer.get_unique_id():
		_status.text = "Status: ELIMINATED"


@rpc('authority', 'call_local', 'reliable')
func winner(id: int, reset: bool = false) -> void:
	_winner_label.text = "Last winner: ???" if reset else "Last winner: %d" % id 
	if reset:
		_status.text = "Status: PLAYING"
	elif id == multiplayer.get_unique_id():
		_status.text = "Status: WINNER"


@rpc('any_peer', 'call_local', 'reliable')
func press_button(id: int, button: int) -> void:
	if !multiplayer.is_server(): return
	if !_alive_players.has(id): return
	if _alive_players[id]: return
	if button < 0 || button >= _alive_players.size(): return
	_alive_players[id] = true
	taken_button.rpc(button)
	if _alive_players.values().has(false): return
	var elim_id: int = _alive_players.keys()[randi() % _alive_players.keys().size()]
	_alive_players.erase(elim_id)
	eliminated.rpc(elim_id)
	if _alive_players.size() == 1:
		winner.rpc(_alive_players.keys()[0])
		stop_game()
	else:
		start_round()


@rpc('authority', 'call_local', 'reliable')
func taken_button(button: int) -> void:
	for child in _doors.get_children():
		if child.text == str(button):
			child.disabled = true


@rpc('authority', 'call_local', 'reliable')
func reset_board(board_size: int) -> void:
	clear_board()
	for i in board_size:
		var b: Button = Button.new()
		b.text = str(i)
		b.pressed.connect(press_button.rpc_id.bind(1, multiplayer.get_unique_id(), i))
		_doors.add_child(b)


@rpc('authority', 'call_local', 'reliable')
func clear_board() -> void:
	for child in _doors.get_children():
		_doors.remove_child(child)


@rpc('authority', 'call_local', 'reliable')
func stop_status() -> void:
	_status.text = "Status: WAITING"
