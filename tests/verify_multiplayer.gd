extends SceneTree

# End-to-end headless verification of EMPED Zero-VPN 4-Char Room Code Multiplayer!
# Expects relay_server/server.mjs running on ws://127.0.0.1:8765.

var _passed := 0
var _failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s%s" % [label, (": " + detail) if detail != "" else ""])

func _wait_until(cond_fn: Callable, timeout_ms: int = 2500) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < timeout_ms:
		if cond_fn.call():
			return true
		OS.delay_msec(10)
		await process_frame
	return cond_fn.call()

func _run() -> void:
	var host_net := NetManager.new()
	var client_net := NetManager.new()
	root.add_child(host_net)
	root.add_child(client_net)

	var st := {
		"code": "",
		"joined": false,
		"host_got_in": false,
		"client_got_snap": false,
	}

	host_net.status_changed.connect(func(s: String) -> void: print("[HOST] %s" % s))
	client_net.status_changed.connect(func(s: String) -> void: print("[CLIENT] %s" % s))
	host_net.room_created.connect(func(code: String, _peers: Array) -> void:
		st["code"] = code
	)
	client_net.room_joined.connect(func(code: String, pid: int, _peers: Array) -> void:
		if code == st["code"] and pid == 2:
			st["joined"] = true
	)
	host_net.game_packet.connect(func(from_peer: int, data: Dictionary) -> void:
		if from_peer == 2 and data.get("k", "") == "in":
			st["host_got_in"] = true
	)
	client_net.game_packet.connect(func(from_peer: int, data: Dictionary) -> void:
		if from_peer == 1 and data.get("k", "") == "snap":
			st["client_got_snap"] = true
	)

	# 1) Host creates 4-char room code
	host_net.create_room("ws://127.0.0.1:8765", "임정혁")
	await _wait_until(func() -> bool: return st["code"] != "", 2500)
	_assert(String(st["code"]).length() == 4 and host_net.is_host(), "host_created_4char_room_code", "code=%s" % st["code"])

	# 2) Client joins using the 4-char code
	client_net.join_room("ws://127.0.0.1:8765", st["code"], "정원")
	await _wait_until(func() -> bool: return st["joined"], 2500)
	_assert(st["joined"] and client_net.is_online() and not client_net.is_host(), "client_joined_with_room_code")

	# 3) Client -> Host input relay & Host -> Client snapshot relay
	client_net.send_to_host({"k": "in", "mx": 1.0, "mz": 0.0, "acts": ["dash", "c"]})
	host_net.send_to_all({"k": "snap", "f": [{"p": [1.0, 0.0, 0.0], "hp": 100.0}]})
	await _wait_until(func() -> bool: return st["host_got_in"] and st["client_got_snap"], 2500)
	_assert(st["host_got_in"], "host_received_client_input_over_relay")
	_assert(st["client_got_snap"], "client_received_host_snapshot_over_relay")

	host_net.disconnect_room(false)
	client_net.disconnect_room(false)
	print("=== MULTIPLAYER VERIFY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
