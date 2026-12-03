class_name NetManager
extends Node

# Core signals (100% backward-compatible with main.gd & ui.gd)
signal status_changed(text: String)
signal room_created(code: String, peers: Array)
signal room_joined(code: String, peer_id: int, peers: Array)
signal peers_updated(peers: Array)
signal room_closed(reason: String)
signal game_packet(from_peer: int, data: Dictionary)

# Extended lobby / RTT / host-migration / connection-state signals
signal room_list_updated(rooms: Array)
signal ping_updated(ping_ms: int)
signal chat_received(peer_id: int, sender_name: String, text: String, timestamp: int)
signal peer_state_updated(peer_id: int, change: String, peers: Array)
signal room_info_updated(room_info: Dictionary)
signal host_migrated(new_host_id: int, new_host_name: String, am_i_host: bool)
signal connection_state_changed(state: String)
signal match_start_received(start_data: Dictionary)

const LOCAL_RELAY_URL := "ws://127.0.0.1:8765"
const PUBLIC_RELAY_URL := "wss://13-124-111-218.sslip.io"
const BACKUP_RELAY_URL := "wss://emped-relay.onrender.com"
const DEFAULT_RELAY_URL := PUBLIC_RELAY_URL
const WEB_GAME_URL := "https://emped-team.github.io/emped/"

const PING_INTERVAL_SEC := 1.25
const PUBLIC_CONNECT_TIMEOUT_SEC := 16.0
const PUBLIC_FAST_PROBE_TIMEOUT_SEC := 8.5
const LOCAL_CONNECT_TIMEOUT_SEC := 5.0
const PUBLIC_MAX_RETRIES := 8
const PUBLIC_COLD_START_BUDGET_SEC := 65.0
const WARMUP_COOLDOWN_MS := 8000
const IDLE_KEEPWARM_INTERVAL_SEC := 240.0
const SNAP_KEYFRAME_INTERVAL := 10
const SNAP_STICKY_TTL := 3

const SNAP_DEFAULT_TEMPLATE := {
	"p": [0.0, 0.0, 0.0],
	"f": [0.0, 1.0],
	"st": 0,
	"hp": 100.0,
	"mhp": 100.0,
	"mp": 0.0,
	"mmp": 100.0,
	"gd": 100.0,
	"sk": 3,
	"sy": 0,
	"ac": 0,
	"sq": 0,
	"it": -1,
	"id": 0,
	"ap": "",
	"am": "",
	"ms": "",
	"es": "",
	"hz": "",
	"apg": 0.0,
	"ppg": 0.0,
	"asq": 0,
	"dd": false,
	"iv": 0.0,
	"fr": 0,
	"aw": 0,
	"ag": 0,
	"hk": "",
	"hs": 0,
	"vy": 0.0,
	"bm": "",
	"bw": "f",
	"em": "",
	"ev": 0,
}

const SNAP_STICKY_KEYS := {
	"st": true,
	"hp": true,
	"sk": true,
	"sy": true,
	"ac": true,
	"sq": true,
	"ap": true,
	"am": true,
	"ms": true,
	"es": true,
	"hz": true,
	"apg": true,
	"ppg": true,
	"asq": true,
	"dd": true,
	"aw": true,
	"hk": true,
	"hs": true,
	"bm": true,
	"bw": true,
	"em": true,
	"ev": true,
}

var ws: WebSocketPeer = null
var relay_url: String = DEFAULT_RELAY_URL
var room_code: String = ""
var my_peer_id: int = 0
var host_peer_id: int = 0
var peers: Array = []
var current_room_info: Dictionary = {}
var public_rooms: Array = []

var current_ping_ms: int = -1
var last_ping_ms: int = -1
var ping_jitter_ms: float = 0.0
var my_ready: bool = false
var my_team: String = "NONE"
var my_style: int = 0
var my_acc: int = 0
var connection_state: String = "offline"
var snapshot_compression_enabled: bool = true

var _pending_action: Dictionary = {}
var _was_open: bool = false
var _connect_elapsed: float = 0.0
var _waking_notified: bool = false
var _retry_count: int = 0
var _retry_delay_timer: float = 0.0
var _public_attempt_start_ms: int = 0
var _last_countdown_sec: int = -1
var _ping_accum: float = 0.0
var _ping_seq: int = 0
var _last_warmup_ms: int = -WARMUP_COOLDOWN_MS
var _idle_keepwarm_accum: float = 0.0
var _warmup_http: HTTPRequest = null
var _rooms_http: HTTPRequest = null
var _last_room_rev: int = 0

# Snapshot delta-compression state (Host outbound & Client inbound)
var _tx_snap_seq: int = 0
var _tx_force_keyframe: bool = true
var _tx_initial_kf_burst: int = 3
var _tx_last_fighters: Array[Dictionary] = []
var _tx_sticky_ttl: Array[Dictionary] = []
var _rx_last_snap_seq: int = 0
var _rx_fighters_state: Array[Dictionary] = []
var _rx_has_keyframe: bool = false
var _rx_last_kf_req_ms: int = 0
var _coalescing_batch: bool = false
var _coalesced_snap_pkt: Dictionary = {}
var _coalesced_snap_from: int = 0
var _last_start_pkt: Dictionary = {}
var _rx_match_started: bool = false
var _rx_last_sync_req_ms: int = 0
var _rx_sync_req_count: int = 0

func _ready() -> void:
	# Silently pre-warm Render public container on boot in interactive builds (skipped in headless QA)
	if DisplayServer.get_name() != "headless":
		call_deferred("_auto_prewarm_public_relay")

func _auto_prewarm_public_relay() -> void:
	if not is_inside_tree():
		return
	if not _is_local_url(relay_url):
		wakeup_relay(relay_url)

func reset_snapshot_compression() -> void:
	# Keep _tx_snap_seq monotonically increasing while connected so round restarts never look like stale seqs!
	_tx_force_keyframe = true
	_tx_initial_kf_burst = 3
	_tx_last_fighters.clear()
	_tx_sticky_ttl.clear()
	_rx_last_snap_seq = 0
	_rx_fighters_state.clear()
	_rx_has_keyframe = false
	_rx_last_kf_req_ms = 0
	_coalesced_snap_pkt = {}
	_coalesced_snap_from = 0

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

func is_socket_open() -> bool:
	return ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN

func is_online() -> bool:
	return is_socket_open() and my_peer_id > 0 and room_code != ""

func is_host() -> bool:
	return is_online() and host_peer_id > 0 and my_peer_id == host_peer_id

func _set_connection_state(next_state: String) -> void:
	if connection_state == next_state:
		return
	connection_state = next_state
	connection_state_changed.emit(next_state)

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

func _is_local_url(u: String) -> bool:
	var low := u.to_lower()
	return low.contains("127.0.0.1") or low.contains("localhost") or low.contains("[::1]")

func get_http_base_url(url: String = "") -> String:
	var norm := _normalize_url(url if url.strip_edges() != "" else relay_url)
	var http_url := norm
	if http_url.begins_with("wss://"):
		http_url = "https://" + http_url.substr(6)
	elif http_url.begins_with("ws://"):
		http_url = "http://" + http_url.substr(5)
	while http_url.ends_with("/"):
		http_url = http_url.substr(0, http_url.length() - 1)
	return http_url

func get_rooms_http_url(url: String = "", mode_filter: String = "") -> String:
	var endpoint := get_http_base_url(url) + "/rooms"
	var clean_mode := mode_filter.strip_edges()
	if clean_mode != "" and clean_mode.to_upper() != "ALL":
		endpoint += "?mode=" + clean_mode.uri_encode()
	return endpoint

# Non-blocking Render free-tier warmup ping (WebGL2 fetch-compatible via HTTPRequest)
func wakeup_relay(url: String = "") -> void:
	var target := _normalize_url(url if url.strip_edges() != "" else relay_url)
	if _is_local_url(target):
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_warmup_ms < WARMUP_COOLDOWN_MS:
		return
	_last_warmup_ms = now_ms
	_idle_keepwarm_accum = 0.0
	if not is_inside_tree():
		return
	if _warmup_http == null:
		_warmup_http = HTTPRequest.new()
		_warmup_http.name = "RelayWarmupHTTP"
		_warmup_http.timeout = 18.0
		add_child(_warmup_http)
		_warmup_http.request_completed.connect(_on_warmup_completed)
	if _warmup_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var health_url := get_http_base_url(target) + "/health"
	_warmup_http.request(health_url)

func _on_warmup_completed(_result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if response_code != 200:
		return
	if connection_state in ["waking", "reconnecting"]:
		status_changed.emit("중계 서버 준비 완료! 즉시 연결합니다...")
		if _retry_delay_timer > 0.02:
			_retry_delay_timer = 0.01
	elif connection_state == "connecting" and ws != null and ws.get_ready_state() == WebSocketPeer.STATE_CONNECTING and _connect_elapsed > 2.5:
		# Stalled pre-wakeup SYN socket: replace immediately now that container HTTP /health is live!
		ws.close()
		_connect_ws()

# Request live public room list via WebSocket (or HTTP fallback if currently in another room)
func request_room_list(url: String = "", mode_filter: String = "") -> void:
	var norm := _normalize_url(url if url.strip_edges() != "" else relay_url)
	if is_socket_open() and norm == relay_url:
		_send_raw({"t": "list_rooms", "mode": mode_filter})
		return
	if room_code != "":
		_http_fetch_room_list(norm, mode_filter)
		return
	_cancel_retry()
	relay_url = norm
	_pending_action = {"t": "list_rooms", "mode": mode_filter}
	_retry_count = 0
	_public_attempt_start_ms = Time.get_ticks_msec()
	_last_countdown_sec = -1
	_connect_ws()

func _http_fetch_room_list(norm_url: String, mode_filter: String = "") -> void:
	if not is_inside_tree():
		return
	if _rooms_http == null:
		_rooms_http = HTTPRequest.new()
		_rooms_http.name = "RoomListHTTP"
		_rooms_http.timeout = 12.0
		add_child(_rooms_http)
		_rooms_http.request_completed.connect(_on_http_rooms_completed)
	if _rooms_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_rooms_http.cancel_request()
	_rooms_http.request(get_rooms_http_url(norm_url, mode_filter))

func _on_http_rooms_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary:
		var list = parsed.get("rooms", [])
		if list is Array:
			public_rooms = list
			room_list_updated.emit(public_rooms)

func create_room(
	url: String,
	player_name: String,
	title: String = "",
	mode: String = "1v1",
	max_players: int = 4,
	is_public: bool = true
) -> void:
	var norm := _normalize_url(url)
	var payload := {
		"t": "create",
		"name": player_name,
		"title": title,
		"mode": mode,
		"max_players": clampi(max_players, 2, 4),
		"is_public": is_public,
		"style": my_style,
		"acc": my_acc,
	}
	if is_socket_open() and norm == relay_url and room_code == "":
		_pending_action = {}
		_send_raw(payload)
		return
	disconnect_room(false)
	relay_url = norm
	_pending_action = payload
	_retry_count = 0
	_public_attempt_start_ms = Time.get_ticks_msec()
	_last_countdown_sec = -1
	_connect_ws()

func join_room(url: String, code: String, player_name: String) -> void:
	var norm := _normalize_url(url)
	var clean_code := code.strip_edges().to_upper()
	if clean_code.length() < 4:
		status_changed.emit("4자리 방 코드를 입력하세요.")
		return
	var payload := {
		"t": "join",
		"code": clean_code,
		"name": player_name,
		"style": my_style,
		"acc": my_acc,
	}
	if is_socket_open() and norm == relay_url and room_code == "":
		_pending_action = {}
		_send_raw(payload)
		return
	disconnect_room(false)
	relay_url = norm
	_pending_action = payload
	_retry_count = 0
	_public_attempt_start_ms = Time.get_ticks_msec()
	_last_countdown_sec = -1
	_connect_ws()

func disconnect_room(emit_signal: bool = true) -> void:
	_cancel_retry()
	if ws != null:
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN and room_code != "":
			_send_raw({"t": "leave"})
		ws.close()
	ws = null
	_was_open = false
	_connect_elapsed = 0.0
	_waking_notified = false
	_public_attempt_start_ms = 0
	_last_countdown_sec = -1
	_pending_action = {}
	_ping_accum = 0.0
	current_ping_ms = -1
	last_ping_ms = -1
	ping_jitter_ms = 0.0
	_last_room_rev = 0
	_tx_snap_seq = 0
	_last_start_pkt.clear()
	_rx_match_started = false
	_rx_last_sync_req_ms = 0
	_rx_sync_req_count = 0
	reset_snapshot_compression()
	var had_room := (room_code != "")
	room_code = ""
	my_peer_id = 0
	host_peer_id = 0
	peers = []
	current_room_info = {}
	my_ready = false
	my_team = "NONE"
	_set_connection_state("offline")
	if emit_signal and had_room:
		room_closed.emit("연결을 종료했습니다.")
	status_changed.emit("오프라인 (솔로/AI 모드)")

# Waiting-room lobby APIs
func send_chat(text: String) -> void:
	if not is_online():
		return
	var clean := text.strip_edges()
	if clean == "":
		return
	_send_raw({"t": "chat", "text": clean.substr(0, 200)})

func toggle_ready() -> void:
	if not is_online():
		return
	my_ready = not my_ready
	_send_raw({"t": "ready", "ready": my_ready})

func set_ready(is_ready: bool) -> void:
	my_ready = is_ready
	if not is_online():
		return
	_send_raw({"t": "ready", "ready": my_ready})

func set_team(team: String) -> void:
	var norm := team.strip_edges().to_upper()
	if norm == "0":
		norm = "BLUE"
	elif norm == "1":
		norm = "RED"
	elif norm != "RED" and norm != "BLUE":
		norm = "NONE"
	my_team = norm
	if not is_online():
		return
	_send_raw({"t": "team", "team": my_team})

func set_loadout(style_id: int, acc_id: int) -> void:
	my_style = maxi(0, style_id)
	my_acc = maxi(0, acc_id)
	if not is_online():
		return
	_send_raw({"t": "loadout", "style": my_style, "acc": my_acc})

func update_room_settings(
	title: String = "",
	mode: String = "",
	max_players: int = 0,
	stage: int = -1,
	in_game_val: int = -1
) -> void:
	if not is_host():
		return
	var payload := {"t": "room_update"}
	if title.strip_edges() != "":
		payload["title"] = title.strip_edges()
	if mode.strip_edges() != "":
		payload["mode"] = mode.strip_edges()
	if max_players >= 2:
		payload["max_players"] = clampi(max_players, 2, 4)
	if stage >= 0:
		payload["stage"] = stage
	if in_game_val >= 0:
		payload["in_game"] = (in_game_val != 0)
		if in_game_val == 0:
			_last_start_pkt.clear()
	_send_raw(payload)

func get_ready_summary() -> Dictionary:
	var total := peers.size()
	var guests := 0
	var ready_guests := 0
	var unready_names: Array[String] = []
	for entry in peers:
		if not (entry is Dictionary):
			continue
		var d: Dictionary = entry
		if bool(d.get("is_host", false)):
			continue
		guests += 1
		if bool(d.get("ready", false)):
			ready_guests += 1
		else:
			var pname := str(d.get("name", "P%d" % int(d.get("peer_id", 0)))).strip_edges()
			unready_names.append(pname if pname != "" else "게스트")
	var unready_guests := guests - ready_guests
	return {
		"total": total,
		"guests": guests,
		"ready_guests": ready_guests,
		"unready_guests": unready_guests,
		"unready_names": unready_names,
		"all_guests_ready": (unready_guests == 0),
	}

func _is_peer_in_start_roster(start_pkt: Dictionary, peer_id: int) -> bool:
	if peer_id <= 0:
		return false
	var roster: Variant = start_pkt.get("roster", [])
	if not (roster is Array):
		return false
	for entry in (roster as Array):
		if entry is Dictionary and int((entry as Dictionary).get("peer_id", 0)) == peer_id:
			return true
	return false

func _maybe_request_start_sync() -> void:
	if not is_online() or is_host() or _rx_match_started:
		return
	if not bool(current_room_info.get("in_game", false)):
		return
	if _rx_sync_req_count >= 6:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _rx_last_sync_req_ms < 450:
		return
	_rx_last_sync_req_ms = now_ms
	_rx_sync_req_count += 1
	send_to_host({"k": "_sync_start_req"})

func send_ping() -> void:
	if not is_socket_open():
		return
	_ping_seq += 1
	_ping_accum = 0.0
	_send_raw({"t": "ping", "ts": Time.get_ticks_msec(), "seq": _ping_seq})

func _snap_values_equal(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		if (typeof(a) == TYPE_INT or typeof(a) == TYPE_FLOAT) and (typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT):
			return absf(float(a) - float(b)) <= 0.0005
		return false
	if a is Array:
		var aa: Array = a
		var bb: Array = b
		if aa.size() != bb.size():
			return false
		for idx in aa.size():
			if absf(float(aa[idx]) - float(bb[idx])) > 0.0005:
				return false
		return true
	if a is float:
		return absf(float(a) - float(b)) <= 0.0005
	return a == b

func _compress_outbound_snapshot(data: Dictionary) -> Dictionary:
	if not snapshot_compression_enabled:
		return data
	var raw_list = data.get("f", null)
	if not (raw_list is Array):
		return data
	var f_arr: Array = raw_list
	_tx_snap_seq += 1
	var is_kf := _tx_force_keyframe or (_tx_initial_kf_burst > 0) or (_tx_snap_seq % SNAP_KEYFRAME_INTERVAL == 1) or (_tx_last_fighters.size() != f_arr.size())
	_tx_force_keyframe = false
	if _tx_initial_kf_burst > 0:
		_tx_initial_kf_burst -= 1
	if is_kf:
		_tx_last_fighters.resize(f_arr.size())
		_tx_sticky_ttl.resize(f_arr.size())
		for i in f_arr.size():
			if _tx_last_fighters[i] == null:
				_tx_last_fighters[i] = {}
			if _tx_sticky_ttl[i] == null:
				_tx_sticky_ttl[i] = {}

	var out_f: Array = []
	for i in f_arr.size():
		var cur_item = f_arr[i]
		if not (cur_item is Dictionary):
			out_f.append(cur_item)
			continue
		var cur_d: Dictionary = cur_item
		var prev_d: Dictionary = _tx_last_fighters[i]
		var ttl_d: Dictionary = _tx_sticky_ttl[i]
		var packed: Dictionary = {}

		if is_kf:
			for k in cur_d.keys():
				var val: Variant = cur_d[k]
				if k == "p":
					packed[k] = val
				elif SNAP_DEFAULT_TEMPLATE.has(k) and _snap_values_equal(val, SNAP_DEFAULT_TEMPLATE[k]):
					continue
				else:
					packed[k] = val
			ttl_d.clear()
		else:
			for k in cur_d.keys():
				var val: Variant = cur_d[k]
				var changed := (not prev_d.has(k)) or (not _snap_values_equal(val, prev_d[k]))
				if changed:
					packed[k] = val
					if SNAP_STICKY_KEYS.has(k):
						ttl_d[k] = SNAP_STICKY_TTL - 1
				elif int(ttl_d.get(k, 0)) > 0:
					packed[k] = val
					ttl_d[k] = int(ttl_d[k]) - 1
					if int(ttl_d[k]) <= 0:
						ttl_d.erase(k)

		_tx_last_fighters[i] = cur_d.duplicate(false)
		out_f.append(packed)

	return {
		"k": "snap",
		"s": _tx_snap_seq,
		"ts": Time.get_ticks_msec(),
		"kf": 1 if is_kf else 0,
		"f": out_f,
	}

func _decompress_inbound_snapshot(from_id: int, payload: Dictionary) -> Variant:
	if not payload.has("s") or not (payload.get("f", null) is Array):
		return payload
	var snap_seq := int(payload.get("s", 0))
	if snap_seq > 0 and _rx_last_snap_seq > 0 and snap_seq <= _rx_last_snap_seq:
		# Drop duplicate or out-of-order stale snapshot
		return null

	var in_arr: Array = payload["f"]
	var is_kf := int(payload.get("kf", 1)) != 0
	var snap_ts := int(payload.get("ts", 0))

	if not is_kf and (not _rx_has_keyframe or _rx_fighters_state.size() != in_arr.size()):
		var now_ms := Time.get_ticks_msec()
		if now_ms - _rx_last_kf_req_ms >= 220:
			_rx_last_kf_req_ms = now_ms
			send_to_peer(from_id, {"k": "_kf_req"})
		return null

	_rx_last_snap_seq = snap_seq
	if is_kf:
		_rx_has_keyframe = true
		_rx_fighters_state.resize(in_arr.size())
		for i in in_arr.size():
			var base_d: Dictionary = SNAP_DEFAULT_TEMPLATE.duplicate(false)
			var delta_item = in_arr[i]
			if delta_item is Dictionary:
				for k in (delta_item as Dictionary).keys():
					base_d[k] = (delta_item as Dictionary)[k]
			_rx_fighters_state[i] = base_d
	else:
		for i in in_arr.size():
			var state_d: Dictionary = _rx_fighters_state[i]
			var delta_item = in_arr[i]
			if delta_item is Dictionary:
				for k in (delta_item as Dictionary).keys():
					state_d[k] = (delta_item as Dictionary)[k]

	var out_arr: Array = []
	for i in _rx_fighters_state.size():
		var merged: Dictionary = _rx_fighters_state[i].duplicate(false)
		merged["_snap_seq"] = snap_seq
		merged["_snap_ts"] = snap_ts
		out_arr.append(merged)

	var out_pkt := payload.duplicate()
	out_pkt["f"] = out_arr
	return out_pkt

func send_to_all(data: Dictionary) -> void:
	if not is_online():
		return
	if str(data.get("k", "")) == "snap":
		_send_raw({"t": "relay", "to": 0, "data": _compress_outbound_snapshot(data)})
		return
	if str(data.get("k", "")) == "start":
		reset_snapshot_compression()
		var start_out := data.duplicate(true)
		start_out["force_sync"] = true
		_last_start_pkt = start_out.duplicate(true)
		_send_raw({"t": "relay", "to": 0, "data": start_out})
		return
	_send_raw({"t": "relay", "to": 0, "data": data})

func send_to_host(data: Dictionary) -> void:
	if not is_online() or is_host():
		return
	var target: Variant = host_peer_id if host_peer_id > 0 else "host"
	_send_raw({"t": "relay", "to": target, "data": data})

func send_to_peer(target_id: int, data: Dictionary) -> void:
	if not is_online():
		return
	_send_raw({"t": "relay", "to": target_id, "data": data})

func _cancel_retry() -> void:
	_retry_delay_timer = 0.0
	_retry_count = 0
	_last_countdown_sec = -1

func _get_public_attempt_elapsed_sec() -> float:
	if _public_attempt_start_ms <= 0:
		return _connect_elapsed
	return maxf(0.0, float(Time.get_ticks_msec() - _public_attempt_start_ms) / 1000.0)

static func get_cold_start_budget_sec() -> float:
	return PUBLIC_COLD_START_BUDGET_SEC

static func can_retry_cold_start(elapsed_sec: float, retry_count: int) -> bool:
	return elapsed_sec < PUBLIC_COLD_START_BUDGET_SEC and retry_count < 24

func _emit_public_waking_countdown() -> void:
	if _is_local_url(relay_url):
		return
	var total_sec := int(floor(_get_public_attempt_elapsed_sec()))
	if total_sec < 2 or total_sec == _last_countdown_sec:
		return
	_last_countdown_sec = total_sec
	_waking_notified = true
	_set_connection_state("waking")
	status_changed.emit("무료 멀티 서버 깨우는 중... (최대 40초 소요, 잠시만 기다려주세요! · %d초)" % total_sec)

func _connect_ws() -> void:
	if not _is_local_url(relay_url):
		wakeup_relay(relay_url)
	ws = WebSocketPeer.new()
	if not OS.has_feature("web"):
		ws.outbound_buffer_size = 262144
		ws.inbound_buffer_size = 262144
	var err := ws.connect_to_url(relay_url)
	if err != OK:
		ws = null
		_set_connection_state("error")
		status_changed.emit("멀티 서버 연결 실패. 잠시 후 다시 시도해 주세요.")
		return
	_was_open = false
	_connect_elapsed = 0.0
	_waking_notified = false
	_set_connection_state("connecting")
	var is_local := _is_local_url(relay_url)
	if _retry_count > 0:
		if is_local:
			status_changed.emit("로컬 멀티 서버 재접속 중... (%d)" % _retry_count)
		else:
			var elapsed_s := int(floor(_get_public_attempt_elapsed_sec()))
			status_changed.emit("무료 멀티 서버 깨우는 중... (최대 40초 소요, 잠시만 기다려주세요! · %d초)" % maxi(1, elapsed_s))
	else:
		status_changed.emit("로컬 멀티 서버 접속 중..." if is_local else "무료 멀티 서버에 연결 중... (잠시만 기다려주세요!)")

func _send_raw(obj: Dictionary) -> void:
	if ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	ws.send_text(JSON.stringify(obj))

func _process(delta: float) -> void:
	if ws == null and _retry_delay_timer <= 0.0:
		if DisplayServer.get_name() != "headless" and not _is_local_url(relay_url):
			_idle_keepwarm_accum += delta
			if _idle_keepwarm_accum >= IDLE_KEEPWARM_INTERVAL_SEC:
				_idle_keepwarm_accum = 0.0
				wakeup_relay(relay_url)
		return

	if _retry_delay_timer > 0.0:
		_retry_delay_timer -= delta
		_emit_public_waking_countdown()
		if _retry_delay_timer <= 0.0:
			_retry_delay_timer = 0.0
			_connect_ws()
		return

	if ws == null:
		return

	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_CONNECTING:
		_connect_elapsed += delta
		var is_local := _is_local_url(relay_url)
		if not is_local:
			_emit_public_waking_countdown()
		var pub_timeout := PUBLIC_FAST_PROBE_TIMEOUT_SEC if _retry_count < 2 else PUBLIC_CONNECT_TIMEOUT_SEC
		var timeout := LOCAL_CONNECT_TIMEOUT_SEC if is_local else pub_timeout
		if _connect_elapsed >= timeout:
			ws.close()
			_handle_socket_closed()
		return

	if st == WebSocketPeer.STATE_OPEN:
		if not _was_open:
			_was_open = true
			_retry_count = 0
			_connect_elapsed = 0.0
			_waking_notified = false
			_public_attempt_start_ms = 0
			_last_countdown_sec = -1
			_set_connection_state("connected")
			if not _pending_action.is_empty():
				_send_raw(_pending_action)
				_pending_action = {}
			send_ping()
		_ping_accum += delta
		if _ping_accum >= PING_INTERVAL_SEC:
			send_ping()
		var ws_batch: Array[String] = []
		while ws != null and ws.get_available_packet_count() > 0:
			ws_batch.append(ws.get_packet().get_string_from_utf8())
		if not ws_batch.is_empty():
			process_packet_batch(ws_batch)
	elif st == WebSocketPeer.STATE_CLOSED:
		_handle_socket_closed()

func _handle_socket_closed() -> void:
	var had_open := _was_open
	var had_room := (room_code != "")
	var pending_t := str(_pending_action.get("t", ""))
	ws = null
	_was_open = false
	_connect_elapsed = 0.0
	_waking_notified = false
	_ping_accum = 0.0
	current_ping_ms = -1
	last_ping_ms = -1
	ping_jitter_ms = 0.0
	reset_snapshot_compression()

	# Auto-retry cold-starting Render public relay up to ~65s before reporting failure
	var total_elapsed := _get_public_attempt_elapsed_sec()
	var can_retry := (
		not had_open
		and not _is_local_url(relay_url)
		and not _pending_action.is_empty()
		and can_retry_cold_start(total_elapsed, _retry_count)
	)
	if can_retry:
		_retry_count += 1
		_retry_delay_timer = clampf(1.4 + 0.45 * float(_retry_count), 1.4, 3.8)
		_set_connection_state("reconnecting")
		var sec_disp := maxi(1, int(floor(total_elapsed)))
		status_changed.emit("무료 멀티 서버 깨우는 중... (최대 40초 소요, 잠시만 기다려주세요! · %d초)" % sec_disp)
		return

	_pending_action = {}
	_retry_count = 0
	_public_attempt_start_ms = 0
	_last_countdown_sec = -1
	room_code = ""
	my_peer_id = 0
	host_peer_id = 0
	peers = []
	current_room_info = {}
	my_ready = false
	my_team = "NONE"
	_last_start_pkt.clear()
	_rx_match_started = false
	_rx_last_sync_req_ms = 0
	_rx_sync_req_count = 0
	_set_connection_state("error")

	var msg: String
	if had_open:
		msg = "중계 서버와 연결이 끊겼습니다."
	elif _is_local_url(relay_url):
		msg = "로컬 중계 서버에 접속할 수 없습니다 (node relay_server/server.mjs 실행 확인)."
	else:
		msg = "온라인 중계 서버에 접속할 수 없습니다. 잠시 후 다시 시도해 주세요."

	status_changed.emit(msg)
	if had_room or pending_t in ["create", "join"]:
		room_closed.emit(msg)

func _sync_my_peer_fields_from_peers() -> void:
	for entry in peers:
		if entry is Dictionary and int(entry.get("peer_id", 0)) == my_peer_id:
			my_ready = bool(entry.get("ready", my_ready))
			my_team = str(entry.get("team", my_team))
			my_style = int(entry.get("style", my_style))
			my_acc = int(entry.get("acc", my_acc))
			if bool(entry.get("is_host", false)):
				host_peer_id = my_peer_id
			break

func _accept_room_revision(info_variant: Variant) -> bool:
	if not (info_variant is Dictionary):
		return true
	var rev := int((info_variant as Dictionary).get("rev", 0))
	if rev <= 0:
		return true
	if _last_room_rev > 0 and rev < _last_room_rev:
		return false
	_last_room_rev = rev
	return true

func _max_players_display() -> int:
	return maxi(2, int(current_room_info.get("max_players", 4)))

func _flush_coalesced_snap() -> void:
	if _coalesced_snap_pkt.is_empty():
		return
	var pkt := _coalesced_snap_pkt
	var fid := _coalesced_snap_from
	_coalesced_snap_pkt = {}
	_coalesced_snap_from = 0
	game_packet.emit(fid, pkt)

func process_packet_batch(raw_packets: Array) -> void:
	_coalescing_batch = true
	for raw in raw_packets:
		_handle_packet(str(raw))
	_coalescing_batch = false
	_flush_coalesced_snap()

func _handle_packet(raw: String) -> void:
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	var t: String = str(d.get("t", ""))
	match t:
		"pong":
			var sent_ts := int(d.get("ts", 0))
			if sent_ts > 0:
				var rtt := maxi(0, Time.get_ticks_msec() - sent_ts)
				if last_ping_ms >= 0:
					var diff := absf(float(rtt - last_ping_ms))
					ping_jitter_ms = lerpf(ping_jitter_ms, diff, 0.35)
				last_ping_ms = rtt
				current_ping_ms = rtt if current_ping_ms < 0 else int(round(float(current_ping_ms) * 0.35 + float(rtt) * 0.65))
				ping_updated.emit(current_ping_ms)
		"room_list":
			var list = d.get("rooms", [])
			public_rooms = list if list is Array else []
			room_list_updated.emit(public_rooms)
		"created":
			reset_snapshot_compression()
			_last_room_rev = 0
			_last_start_pkt.clear()
			_rx_match_started = false
			_rx_last_sync_req_ms = 0
			_rx_sync_req_count = 0
			room_code = str(d.get("code", ""))
			my_peer_id = int(d.get("peer_id", 1))
			host_peer_id = int(d.get("host_id", my_peer_id))
			peers = d.get("peers", [])
			var info = d.get("room", {})
			_accept_room_revision(info)
			current_room_info = info if info is Dictionary else {}
			_sync_my_peer_fields_from_peers()
			status_changed.emit("방 생성 완료! 코드: %s (참가자 %d/%d)" % [room_code, peers.size(), _max_players_display()])
			room_created.emit(room_code, peers)
			if not current_room_info.is_empty():
				room_info_updated.emit(current_room_info)
		"joined":
			reset_snapshot_compression()
			_last_room_rev = 0
			_last_start_pkt.clear()
			_rx_match_started = false
			_rx_last_sync_req_ms = 0
			_rx_sync_req_count = 0
			room_code = str(d.get("code", ""))
			my_peer_id = int(d.get("peer_id", 2))
			host_peer_id = int(d.get("host_id", 1))
			peers = d.get("peers", [])
			var info = d.get("room", {})
			_accept_room_revision(info)
			current_room_info = info if info is Dictionary else {}
			_sync_my_peer_fields_from_peers()
			status_changed.emit("방 '%s' 참가 완료! [준비 READY] 또는 방장 시작 시 자동 입장" % room_code)
			room_joined.emit(room_code, my_peer_id, peers)
			if not current_room_info.is_empty():
				room_info_updated.emit(current_room_info)
			if bool(current_room_info.get("in_game", false)) and not is_host():
				_maybe_request_start_sync()
		"peer_joined":
			var info = d.get("room", {})
			if not _accept_room_revision(info):
				return
			_tx_force_keyframe = true
			peers = d.get("peers", [])
			if d.has("host_id"):
				host_peer_id = int(d.get("host_id", host_peer_id))
			if info is Dictionary and not info.is_empty():
				current_room_info = info
				room_info_updated.emit(current_room_info)
			status_changed.emit("방 '%s' — %s 님 입장! (%d/%d)" % [room_code, str(d.get("name", "")), peers.size(), _max_players_display()])
			peers_updated.emit(peers)
		"peer_left":
			var info = d.get("room", {})
			if not bool(d.get("host_closed", false)) and not _accept_room_revision(info):
				return
			_tx_force_keyframe = true
			peers = d.get("peers", [])
			if info is Dictionary and not info.is_empty():
				current_room_info = info
				room_info_updated.emit(current_room_info)
			if bool(d.get("host_closed", false)):
				room_code = ""
				my_peer_id = 0
				host_peer_id = 0
				current_room_info = {}
				reset_snapshot_compression()
				status_changed.emit("방장이 방을 종료했습니다.")
				room_closed.emit("방장이 방을 종료했습니다.")
			else:
				if d.has("host_id"):
					host_peer_id = int(d.get("host_id", host_peer_id))
				if bool(d.get("host_migrated", false)):
					reset_snapshot_compression()
					host_peer_id = int(d.get("new_host_id", host_peer_id))
					_sync_my_peer_fields_from_peers()
					var new_name := str(d.get("new_host_name", ""))
					if is_host():
						status_changed.emit("방장이 퇴장하여 내가 새 방장이 되었습니다! (%d/%d)" % [peers.size(), _max_players_display()])
					else:
						status_changed.emit("방장 위임: %s 님이 새 방장이 되었습니다 (%d/%d)" % [new_name, peers.size(), _max_players_display()])
				else:
					status_changed.emit("방 '%s' — 참가자 퇴장 (%d/%d)" % [room_code, peers.size(), _max_players_display()])
				peers_updated.emit(peers)
		"host_migrated":
			reset_snapshot_compression()
			host_peer_id = int(d.get("new_host_id", host_peer_id))
			var p_list = d.get("peers", [])
			if p_list is Array and not p_list.is_empty():
				peers = p_list
			var info = d.get("room", {})
			_accept_room_revision(info)
			if info is Dictionary and not info.is_empty():
				current_room_info = info
				room_info_updated.emit(current_room_info)
			_sync_my_peer_fields_from_peers()
			host_migrated.emit(host_peer_id, str(d.get("new_host_name", "")), is_host())
		"chat":
			chat_received.emit(
				int(d.get("peer_id", 0)),
				str(d.get("name", "")),
				str(d.get("text", "")),
				int(d.get("ts", 0))
			)
		"peer_state":
			var info = d.get("room", {})
			if not _accept_room_revision(info):
				return
			var p_list = d.get("peers", [])
			if p_list is Array:
				peers = p_list
			if info is Dictionary and not info.is_empty():
				current_room_info = info
				room_info_updated.emit(current_room_info)
			_sync_my_peer_fields_from_peers()
			peer_state_updated.emit(int(d.get("peer_id", 0)), str(d.get("change", "")), peers)
			peers_updated.emit(peers)
		"room_updated":
			var info = d.get("room", {})
			if not _accept_room_revision(info):
				return
			if info is Dictionary and not info.is_empty():
				current_room_info = info
				if bool(current_room_info.get("in_game", false)):
					if not is_host() and not _rx_match_started:
						_maybe_request_start_sync()
				else:
					_rx_match_started = false
					_rx_sync_req_count = 0
					_last_start_pkt.clear()
				room_info_updated.emit(current_room_info)
			var p_list = d.get("peers", [])
			if p_list is Array and not p_list.is_empty():
				peers = p_list
				peers_updated.emit(peers)
		"error":
			var err_msg := str(d.get("message", "알 수 없는 오류"))
			status_changed.emit("오류: %s" % err_msg)
		"msg":
			var from_id := int(d.get("from", 0))
			var payload = d.get("data", {})
			if payload is Dictionary:
				var pkt_d: Dictionary = payload
				var k_str := str(pkt_d.get("k", ""))
				if k_str == "_kf_req":
					_tx_force_keyframe = true
					return
				if k_str == "_sync_start_req":
					if is_host() and not _last_start_pkt.is_empty() and from_id > 0:
						if _is_peer_in_start_roster(_last_start_pkt, from_id):
							_tx_force_keyframe = true
							send_to_peer(from_id, _last_start_pkt)
						else:
							send_to_peer(from_id, {"k": "_match_busy"})
					return
				if k_str == "_match_busy":
					_rx_sync_req_count = 99
					status_changed.emit("현재 대전이 진행 중입니다. 이번 판이 끝나면 방장 시작과 함께 자동 입장합니다!")
					return
				if k_str == "start":
					_flush_coalesced_snap()
					reset_snapshot_compression()
					_rx_match_started = true
					_rx_sync_req_count = 0
					my_ready = true
					status_changed.emit("방장이 대전을 시작했습니다! 전원 자동 동기화 입장 중...")
					game_packet.emit(from_id, pkt_d)
					match_start_received.emit(pkt_d)
					return
				elif k_str == "snap":
					if not is_host() and not _rx_match_started and bool(current_room_info.get("in_game", false)):
						_maybe_request_start_sync()
					var unpacked = _decompress_inbound_snapshot(from_id, pkt_d)
					if unpacked == null:
						return
					pkt_d = unpacked
					if _coalescing_batch:
						_coalesced_snap_from = from_id
						_coalesced_snap_pkt = pkt_d
						return
				game_packet.emit(from_id, pkt_d)
