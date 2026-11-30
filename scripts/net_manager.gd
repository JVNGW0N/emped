class_name NetManager
extends Node

signal status_changed(text: String)
signal room_created(code: String, peers: Array)
signal room_joined(code: String, peer_id: int, peers: Array)
signal peers_updated(peers: Array)
signal room_closed(reason: String)
signal game_packet(from_peer: int, data: Dictionary)

const LOCAL_RELAY_URL := "ws://127.0.0.1:8765"
const PUBLIC_RELAY_URL := "wss://emped-relay.onrender.com"
const DEFAULT_RELAY_URL := PUBLIC_RELAY_URL
const WEB_GAME_URL := "https://ljh-9809.github.io/emped-play/"

var ws: WebSocketPeer = null
var relay_url: String = DEFAULT_RELAY_URL
var room_code: String = ""
var my_peer_id: int = 0
var peers: Array = []

var _pending_action: Dictionary = {}
var _was_open: bool = false

static func get_web_query_param(key: String) -> String:
	if not OS.has_feature("web"):
		return ""
	var safe_key := key.replace("'", "")
	var js := "new URLSearchParams(window.location.search).get('%s') || ''" % safe_key
	var res = JavaScriptBridge.eval(js)
	return str(res).strip_edges() if res != null else ""

static func build_share_url(code: String, current_relay: String) -> String:
	var base := WEB_GAME_URL
	if OS.has_feature("web"):
		var loc = JavaScriptBridge.eval("window.location.origin + window.location.pathname")
		if loc != null and str(loc).begins_with("http"):
			base = str(loc)
	var clean_code := code.strip_edges().to_upper()
	var url := "%s?room=%s" % [base, clean_code]
	var clean_relay := current_relay.strip_edges()
	if clean_relay != "" and clean_relay != PUBLIC_RELAY_URL and clean_relay != LOCAL_RELAY_URL:
		url += "&relay=%s" % clean_relay.uri_encode()
	return url

func is_online() -> bool:
	return ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN and my_peer_id > 0 and room_code != ""

func is_host() -> bool:
	return is_online() and my_peer_id == 1

func _normalize_url(raw: String) -> String:
	var u := raw.strip_edges()
	if u == "":
		return DEFAULT_RELAY_URL
	if u.begins_with("https://"):
		u = "wss://" + u.substr(8)
	elif u.begins_with("http://"):
		u = "ws://" + u.substr(7)
	elif not u.begins_with("ws://") and not u.begins_with("wss://"):
		u = "ws://" + u
	return u

func create_room(url: String, player_name: String) -> void:
	disconnect_room(false)
	relay_url = _normalize_url(url)
	_pending_action = {"t": "create", "name": player_name}
	_connect_ws()

func join_room(url: String, code: String, player_name: String) -> void:
	disconnect_room(false)
	relay_url = _normalize_url(url)
	var clean_code := code.strip_edges().to_upper()
	if clean_code.length() < 4:
		status_changed.emit("4자리 방 코드를 입력하세요.")
		return
	_pending_action = {"t": "join", "code": clean_code, "name": player_name}
	_connect_ws()

func disconnect_room(emit_signal: bool = true) -> void:
	if ws != null:
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_send_raw({"t": "leave"})
		ws.close()
	ws = null
	_was_open = false
	_pending_action = {}
	var had_room := (room_code != "")
	room_code = ""
	my_peer_id = 0
	peers = []
	if emit_signal and had_room:
		room_closed.emit("연결을 종료했습니다.")
	status_changed.emit("오프라인 (솔로/AI 모드)")

func send_to_all(data: Dictionary) -> void:
	if not is_online():
		return
	_send_raw({"t": "relay", "to": 0, "data": data})

func send_to_host(data: Dictionary) -> void:
	if not is_online() or is_host():
		return
	_send_raw({"t": "relay", "to": 1, "data": data})

func send_to_peer(target_id: int, data: Dictionary) -> void:
	if not is_online():
		return
	_send_raw({"t": "relay", "to": target_id, "data": data})

func _connect_ws() -> void:
	ws = WebSocketPeer.new()
	ws.outbound_buffer_size = 262144
	ws.inbound_buffer_size = 262144
	var err := ws.connect_to_url(relay_url)
	if err != OK:
		ws = null
		status_changed.emit("중계 서버 연결 실패 (%s)" % relay_url)
		return
	_was_open = false
	status_changed.emit("중계 서버 접속 중... (%s)" % relay_url)

func _send_raw(obj: Dictionary) -> void:
	if ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	ws.send_text(JSON.stringify(obj))

func _process(_delta: float) -> void:
	if ws == null:
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _was_open:
			_was_open = true
			if not _pending_action.is_empty():
				_send_raw(_pending_action)
				_pending_action = {}
		while ws.get_available_packet_count() > 0:
			var pkt := ws.get_packet().get_string_from_utf8()
			_handle_packet(pkt)
	elif st == WebSocketPeer.STATE_CLOSED:
		var had_open := _was_open
		ws = null
		_was_open = false
		room_code = ""
		my_peer_id = 0
		peers = []
		var msg := "중계 서버와 연결이 끊겼습니다." if had_open else "중계 서버에 접속할 수 없습니다 (relay_server가 켜져 있는지 확인하세요)."
		status_changed.emit(msg)
		room_closed.emit(msg)

func _handle_packet(raw: String) -> void:
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	var t: String = str(d.get("t", ""))
	match t:
		"created":
			room_code = str(d.get("code", ""))
			my_peer_id = int(d.get("peer_id", 1))
			peers = d.get("peers", [])
			status_changed.emit("방 생성 완료! 코드: %s (참가자 %d/4)" % [room_code, peers.size()])
			room_created.emit(room_code, peers)
		"joined":
			room_code = str(d.get("code", ""))
			my_peer_id = int(d.get("peer_id", 2))
			peers = d.get("peers", [])
			status_changed.emit("방 '%s' 참가 완료! 방장 시작 대기 중..." % room_code)
			room_joined.emit(room_code, my_peer_id, peers)
		"peer_joined":
			peers = d.get("peers", [])
			status_changed.emit("방 '%s' — %s 님 입장! (%d/4)" % [room_code, str(d.get("name", "")), peers.size()])
			peers_updated.emit(peers)
		"peer_left":
			peers = d.get("peers", [])
			if bool(d.get("host_closed", false)):
				room_code = ""
				my_peer_id = 0
				status_changed.emit("방장이 방을 종료했습니다.")
				room_closed.emit("방장이 방을 종료했습니다.")
			else:
				status_changed.emit("방 '%s' — 참가자 퇴장 (%d/4)" % [room_code, peers.size()])
				peers_updated.emit(peers)
		"error":
			var err_msg := str(d.get("message", "알 수 없는 오류"))
			status_changed.emit("오류: %s" % err_msg)
		"msg":
			var from_id := int(d.get("from", 0))
			var payload = d.get("data", {})
			if payload is Dictionary:
				game_packet.emit(from_id, payload)
