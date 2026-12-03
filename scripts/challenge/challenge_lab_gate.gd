class_name ChallengeLabGate
extends RefCounted

## Non-public prototype IP exposure gate (?lab=1) for Challenge Theme Campaigns.
##
## Policy:
## - On Web builds (OS.has_feature("web")):
##     Challenge theme campaign entry is HIDDEN by default in public lobby.
##     Only unlocked when window.location.search contains ?lab=1 (or lab=true).
## - On PC / Editor / Headless builds:
##     Unlocked by default so developers & automated QA can access and verify directly.
## - Provides deterministic test override hooks for headless verification without
##   needing a live browser runtime.

static var _test_override_active: bool = false
static var _test_force_web: bool = false
static var _test_search_string: String = ""


## Pure parser for URL query strings (e.g., "?lab=1", "?room=ABCD&lab=1", "lab=true").
static func parse_lab_flag_from_search(search_str: String) -> bool:
	var s := search_str.strip_edges()
	if s.is_empty():
		return false
	if s.begins_with("?"):
		s = s.substr(1)
	var hash_idx := s.find("#")
	if hash_idx >= 0:
		s = s.substr(0, hash_idx)
	for raw_pair in s.split("&", false):
		var pair := raw_pair.strip_edges()
		if pair.is_empty():
			continue
		var eq_idx := pair.find("=")
		if eq_idx < 0:
			continue
		var k := pair.substr(0, eq_idx).strip_edges().to_lower()
		var v := pair.substr(eq_idx + 1).strip_edges().to_lower()
		if k == "lab" and (v == "1" or v == "true"):
			return true
	return false


## Evaluates whether the ?lab=1 Challenge Campaign prototype gate is currently open.
static func is_challenge_unlocked() -> bool:
	if _test_override_active:
		if not _test_force_web:
			return true
		return parse_lab_flag_from_search(_test_search_string)
	if not OS.has_feature("web"):
		return true
	return parse_lab_flag_from_search(_read_browser_location_search())


## Returns true if the current environment is evaluated as a Web build.
static func is_web_runtime() -> bool:
	if _test_override_active:
		return _test_force_web
	return OS.has_feature("web")


## Reads window.location.search safely in Godot WebGL2 builds.
static func _read_browser_location_search() -> String:
	if not OS.has_feature("web"):
		return ""
	var raw: Variant = JavaScriptBridge.eval("window.location.search || ''")
	return str(raw) if raw != null else ""


## Enables deterministic unit testing of Web / ?lab=1 gate behavior in headless mode.
static func set_test_override(force_web: bool, simulated_search: String = "") -> void:
	_test_override_active = true
	_test_force_web = force_web
	_test_search_string = simulated_search


## Restores default runtime evaluation.
static func clear_test_override() -> void:
	_test_override_active = false
	_test_force_web = false
	_test_search_string = ""
