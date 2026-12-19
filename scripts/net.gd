extends Node
## Online play over a dumb WebSocket relay (see server/server.js).
## Host (mode="host") runs the authoritative simulation; its browser is the
## server. Guest (mode="guest") sends only its P2 input bitmask and renders
## the host's snapshots. The relay just pairs two clients by room code and
## forwards messages verbatim.

signal paired
signal event_received(event_name: String, data: Dictionary)
signal peer_gone
signal connection_failed

const DEFAULT_SERVER_URL := "ws://127.0.0.1:8080"
const BIT_P2_LEFT := 1
const BIT_P2_RIGHT := 2
const BIT_P2_ACTION := 4
const BIT_P2_JUMP := 8

var server_url: String = DEFAULT_SERVER_URL
var mode: String = "" # "", "host", "guest"
var room_code: String = ""
var is_paired: bool = false
var debug: bool = false

# Host-side: guest input state (updated from relay packets each frame).
var remote_bits: int = 0
var remote_just_bits: int = 0
var _prev_remote_bits: int = 0

# Guest-side: newest snapshot from the host (applied by main.gd each frame).
var latest_snapshot: Dictionary = {}

var _peer: WebSocketPeer = null
var _join_sent: bool = false
var _failed_emitted: bool = false
var _input_timer: float = 0.0
var _snap_logged: bool = false
var _last_logged_bits: int = -1


func _ready() -> void:
	_parse_launch_args()


func _parse_launch_args() -> void:
	var url_override := ""
	var cli_role := ""
	var cli_room := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--server="):
			url_override = arg.trim_prefix("--server=")
		elif arg.begins_with("--net-host="):
			cli_role = "host"
			cli_room = arg.trim_prefix("--net-host=")
		elif arg.begins_with("--net-guest="):
			cli_role = "guest"
			cli_room = arg.trim_prefix("--net-guest=")
		elif arg == "--net-debug":
			debug = true
	if OS.has_feature("web"):
		var query: String = JavaScriptBridge.eval("window.location.search")
		for part: String in query.trim_prefix("?").split("&"):
			if part.begins_with("server="):
				url_override = part.trim_prefix("server=").uri_decode()
	if url_override != "":
		server_url = url_override
	if cli_role != "" and cli_room != "":
		if cli_role == "host":
			start_host(cli_room)
		else:
			start_guest(cli_room)


func is_online() -> bool:
	return mode != ""


func is_host_role() -> bool:
	return mode == "host"


func is_guest_online() -> bool:
	return mode == "guest"


func start_host(room: String) -> void:
	mode = "host"
	room_code = room.to_upper()
	_connect()
	_log("hosting room %s at %s" % [room_code, server_url])


func start_guest(room: String, url: String = "") -> void:
	mode = "guest"
	room_code = room.to_upper()
	if url != "":
		server_url = url
	_connect()
	_log("joining room %s at %s" % [room_code, server_url])


func _connect() -> void:
	_peer = WebSocketPeer.new()
	var err: Error = _peer.connect_to_url(server_url)
	if err != OK:
		_log("connect_to_url failed: %d" % err)
		_mark_failed()


func _mark_failed() -> void:
	if not _failed_emitted:
		_failed_emitted = true
		connection_failed.emit()


func send_packet(data: Dictionary) -> void:
	if _peer != null and _peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_peer.send(JSON.stringify(data).to_utf8_buffer(), WebSocketPeer.WRITE_MODE_TEXT)


func send_event(event_name: String, data: Dictionary = {}) -> void:
	_log("send_event %s (paired=%s)" % [event_name, is_paired])
	send_packet({"t": "event", "event": event_name, "data": data})


func send_snapshot(snap: Dictionary) -> void:
	send_packet({"t": "snap", "snap": snap})


func _process(delta: float) -> void:
	# Refresh edge state for host-side remote input consumers this frame.
	remote_just_bits = remote_bits & ~_prev_remote_bits
	_prev_remote_bits = remote_bits

	if _peer == null:
		return
	_peer.poll()
	var state: int = _peer.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not _join_sent:
			_join_sent = true
			send_packet({"t": "join", "room": room_code, "role": mode})
	elif state == WebSocketPeer.STATE_CLOSED:
		if is_paired:
			is_paired = false
			peer_gone.emit()
		elif mode != "":
			_mark_failed()

	while _peer.get_available_packet_count() > 0:
		var bytes: PackedByteArray = _peer.get_packet()
		_handle_message(bytes.get_string_from_utf8())

	if mode == "guest" and is_paired:
		_input_timer -= delta
		if _input_timer <= 0.0:
			_input_timer = 1.0 / 60.0
			var bits: int = 0
			if Input.is_action_pressed("p2_left") or Input.is_action_pressed("p2_move_left"):
				bits |= BIT_P2_LEFT
			if Input.is_action_pressed("p2_right") or Input.is_action_pressed("p2_move_right"):
				bits |= BIT_P2_RIGHT
			if Input.is_action_pressed("p2_action"):
				bits |= BIT_P2_ACTION
			if Input.is_action_pressed("p2_jump"):
				bits |= BIT_P2_JUMP
			send_packet({"t": "input", "bits": bits})


func _handle_message(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed
	var kind: String = str(msg.get("t", ""))
	match kind:
		"paired":
			is_paired = true
			_log("paired in room %s as %s" % [room_code, mode])
			paired.emit()
		"input":
			remote_bits = int(msg.get("bits", 0))
			if debug and remote_bits != _last_logged_bits:
				_last_logged_bits = remote_bits
				_log("host received guest bits=%d" % remote_bits)
		"snap":
			latest_snapshot = msg.get("snap", {})
		"event":
			event_received.emit(str(msg.get("event", "")), msg.get("data", {}))
		"peer_gone":
			var was_paired: bool = is_paired
			is_paired = false
			if was_paired:
				peer_gone.emit()
		"error":
			_log("relay error: %s" % str(msg.get("msg", "")))
			_mark_failed()


func _exit_tree() -> void:
	if _peer != null:
		_peer.close()


# --- Host-side helpers for reading the guest's (P2) remote input ---

func _bit_for_action(action: String) -> int:
	match action:
		"p2_left":
			return BIT_P2_LEFT
		"p2_right":
			return BIT_P2_RIGHT
		"p2_action":
			return BIT_P2_ACTION
		"p2_jump":
			return BIT_P2_JUMP
	return 0


func remote_pressed(action: String) -> bool:
	return remote_bits & _bit_for_action(action) != 0


func remote_just(action: String) -> bool:
	return remote_just_bits & _bit_for_action(action) != 0


func remote_axis() -> float:
	var axis: float = 0.0
	if remote_bits & BIT_P2_LEFT:
		axis -= 1.0
	if remote_bits & BIT_P2_RIGHT:
		axis += 1.0
	return axis


func _log(msg: String) -> void:
	if debug:
		print("[NET-DEBUG] ", msg)
