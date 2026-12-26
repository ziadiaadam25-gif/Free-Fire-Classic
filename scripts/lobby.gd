extends Control

# Fan-made classic-style lobby and account-flow UI prototype.
# No official Garena assets or real account backend are included.
var english := false
var page_panel: Panel
var current_page := "welcome"
var account_store := ConfigFile.new()
var session_username := ""
var login_email_input: LineEdit
var login_pass_input: LineEdit
var signup_email_input: LineEdit
var signup_pass_input: LineEdit
var signup_confirm_input: LineEdit
var auth_busy := false
const ACCOUNT_FILE := "user://classic_accounts.cfg"
const SUPABASE_URL := "https://dgdiaqcrinagnaqdhlmo.supabase.co"
const SUPABASE_PUBLISHABLE_KEY := "sb_publishable_spG8nmckDnEekJqesB2GeA_0_reKnAA"
const GOLD := Color(1.0, 0.68, 0.16)
const WHITE := Color(0.95, 0.95, 0.92)
const MUTED := Color(0.70, 0.73, 0.75)

func _ready() -> void:
    account_store.load(ACCOUNT_FILE)
    # Draw a visible startup screen immediately; never wait on mobile network first.
    await _show_loading("جاري تشغيل Free Fire Classic...")
    var restored := await _restore_session()
    if restored:
        await _show_loading("جاري تحميل حسابك...")
        _show_lobby()
    else:
        _show_welcome()

func _auth_request(method: int, endpoint: String, payload: Dictionary = {}, access_token: String = "") -> Dictionary:
    var http := HTTPRequest.new()
    http.timeout = 12.0
    add_child(http)
    var headers := PackedStringArray([
        "apikey: " + SUPABASE_PUBLISHABLE_KEY,
        "Content-Type: application/json"
    ])
    if access_token != "":
        headers.append("Authorization: Bearer " + access_token)
    var body := ""
    if not payload.is_empty():
        body = JSON.stringify(payload)
    var request_error := http.request(SUPABASE_URL + endpoint, headers, method, body)
    if request_error != OK:
        http.queue_free()
        return {"ok": false, "error": "تعذّر الاتصال بالخدمة. جرّب مرة أخرى."}
    var response: Array = await http.request_completed
    http.queue_free()
    var code: int = response[1]
    var raw: PackedByteArray = response[3]
    var parsed = JSON.parse_string(raw.get_string_from_utf8())
    if code < 200 or code >= 300:
        var message := "تعذّر إتمام العملية."
        if parsed is Dictionary:
            message = str(parsed.get("msg", parsed.get("message", parsed.get("error_description", parsed.get("error", message)))))
        return {"ok": false, "error": message, "status": code}
    return {"ok": true, "data": parsed}

func _restore_session() -> bool:
    var refresh_token := str(account_store.get_value("session", "refresh_token", ""))
    if refresh_token == "":
        return false
    var result: Dictionary = await _auth_request(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token})
    if not result.get("ok", false):
        account_store.set_value("session", "refresh_token", "")
        account_store.set_value("session", "email", "")
        account_store.save(ACCOUNT_FILE)
        return false
    var data: Dictionary = result.get("data", {})
    var new_refresh := str(data.get("refresh_token", refresh_token))
    account_store.set_value("session", "refresh_token", new_refresh)
    session_username = str(account_store.get_value("session", "email", "PLAYER")).get_slice("@", 0)
    account_store.save(ACCOUNT_FILE)
    return true

func _show_auth_message(message: String, y := 610) -> void:
    _label(self, message, Vector2(390, y), Vector2(500, 34), 14, GOLD, true)

func _show_loading(message := "جاري تحميل اللعبة...") -> void:
    _clear()
    _background()
    # Use the existing complete app icon as a temporary loading emblem.
    var emblem := TextureRect.new()
    emblem.texture = load("res://assets/classic_icon.svg")
    emblem.position = Vector2(490, 175)
    emblem.size = Vector2(300, 220)
    emblem.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
    emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    add_child(emblem)
    _label(self, "FREE FIRE CLASSIC", Vector2(390, 405), Vector2(500, 42), 25, GOLD, true)
    _label(self, message, Vector2(390, 450), Vector2(500, 30), 16, WHITE, true)
    var bar := ProgressBar.new()
    bar.position = Vector2(340, 510)
    bar.size = Vector2(600, 18)
    bar.min_value = 0
    bar.max_value = 100
    bar.value = 0
    bar.show_percentage = true
    var fill := StyleBoxFlat.new()
    fill.bg_color = GOLD
    fill.set_corner_radius_all(5)
    bar.add_theme_stylebox_override("fill", fill)
    var track := StyleBoxFlat.new()
    track.bg_color = Color(0.13, 0.14, 0.15)
    track.set_corner_radius_all(5)
    bar.add_theme_stylebox_override("background", track)
    add_child(bar)
    var tween := create_tween()
    tween.tween_property(bar, "value", 100.0, 2.0)
    await tween.finished

func _enter_lobby() -> void:
    await _show_loading("جاري فحص ملفات اللعبة وتحميل اللوبي...")
    _show_lobby()

