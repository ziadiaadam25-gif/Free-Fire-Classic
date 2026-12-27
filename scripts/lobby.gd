extends Control

# Independent classic-inspired game shell. Godot is only the runtime; its name/logo
# are not shown in the player-facing screens.
const ACCOUNT_FILE := "user://classic_accounts.cfg"
const SUPABASE_URL := "https://dgdiaqcrinagnaqdhlmo.supabase.co"
const SUPABASE_PUBLISHABLE_KEY := "sb_publishable_spG8pmckDnEekJqesB2GeA_0_reKnAA"
const GOLD := Color(1.0, 0.68, 0.16)
const WHITE := Color(0.95, 0.95, 0.92)
const MUTED := Color(0.70, 0.73, 0.75)
const DARK := Color(0.035, 0.045, 0.065)

var account_store := ConfigFile.new()
var session_username := "PLAYER"
var auth_busy := false
var content_box: VBoxContainer
var status_label: Label
var login_email_input: LineEdit
var login_pass_input: LineEdit
var signup_email_input: LineEdit
var signup_pass_input: LineEdit
var verify_code_input: LineEdit
var profile_name_input: LineEdit
var gender_option: OptionButton

func _ready() -> void:
    account_store.load(ACCOUNT_FILE)
    await _show_garena_intro()
    await _show_loading("جاري تشغيل Free Fire Classic...")
    if await _restore_session():
        await _show_loading("جاري تحميل ملف اللاعب...")
        if bool(ClassicData.profile.get("identity_completed", false)):
            _show_lobby()
        else:
            _show_profile_setup()
    else:
        _show_welcome()

func _auth_request(method: int, endpoint: String, payload: Dictionary = {}) -> Dictionary:
    var http := HTTPRequest.new()
    http.timeout = 18.0
    add_child(http)
    var headers := PackedStringArray([
        "apikey: " + SUPABASE_PUBLISHABLE_KEY,
        "Content-Type: application/json"
    ])
    var request_error := http.request(SUPABASE_URL + endpoint, headers, method, JSON.stringify(payload))
    if request_error != OK:
        http.queue_free()
        return {"ok": false, "status": 0, "error": "تعذّر بدء الاتصال. تحقّق من الإنترنت وحاول مجدداً."}
    var response: Array = await http.request_completed
    http.queue_free()
    var code: int = int(response[1])
    var raw: PackedByteArray = response[3]
    var parsed = JSON.parse_string(raw.get_string_from_utf8())
    if code < 200 or code >= 300:
        var message := "تعذّر إتمام العملية. حاول مرة أخرى."
        if parsed is Dictionary:
            message = str(parsed.get("msg", parsed.get("message", parsed.get("error_description", parsed.get("error", message)))))
        return {"ok": false, "error": message, "status": code}
    return {"ok": true, "data": parsed if parsed is Dictionary else {}}

func _restore_session() -> bool:
    if bool(account_store.get_value("session", "guest_mode", false)):
        var guest_id := str(account_store.get_value("session", "guest_id", ""))
        if guest_id.is_empty():
            guest_id = Crypto.new().generate_random_bytes(16).hex_encode()
            account_store.set_value("session", "guest_id", guest_id)
            account_store.save(ACCOUNT_FILE)
        ClassicData.load_profile_for_identity("guest:" + guest_id)
        session_username = str(ClassicData.profile.get("display_name", "GUEST"))
        return true
    var refresh_token := str(account_store.get_value("session", "refresh_token", ""))
    if refresh_token.is_empty():
        return false
    var result: Dictionary = await _auth_request(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token})
    if not result.get("ok", false):
        # Keep the saved refresh token when the failure may be temporary
        # (offline, timeout, server error). Clear it only when Supabase
        # explicitly rejects the refresh token as invalid or expired.
        var status := int(result.get("status", 0))
        if status == 400 or status == 401 or status == 403:
            account_store.erase_section("session")
            account_store.save(ACCOUNT_FILE)
        return false
    var data: Dictionary = result.get("data", {})
    account_store.set_value("session", "refresh_token", str(data.get("refresh_token", refresh_token)))
    account_store.set_value("session", "guest_mode", false)
    var user_data: Dictionary = data.get("user", {}) if data.get("user", {}) is Dictionary else {}
    var user_id := str(user_data.get("id", account_store.get_value("session", "user_id", "")))
    if user_id.is_empty():
        user_id = str(account_store.get_value("session", "email", "")).strip_edges().to_lower()
    account_store.set_value("session", "user_id", user_id)
    var email := str(account_store.get_value("session", "email", ""))
    session_username = email.get_slice("@", 0) if email.contains("@") else "PLAYER"
    account_store.save(ACCOUNT_FILE)
    if not user_id.is_empty():
        ClassicData.load_profile_for_identity("user:" + user_id)
        ClassicData.profile["account_mode"] = "email"
        ClassicData.call("_save_profile")
    return true

func _save_authenticated_session(data: Dictionary, email: String) -> bool:
    var refresh_token := str(data.get("refresh_token", ""))
    if refresh_token.is_empty():
        return false
    var user_data: Dictionary = data.get("user", {}) if data.get("user", {}) is Dictionary else {}
    var user_id := str(user_data.get("id", ""))
    if user_id.is_empty():
        user_id = email.strip_edges().to_lower()
    account_store.set_value("session", "refresh_token", refresh_token)
    account_store.set_value("session", "email", email)
    account_store.set_value("session", "user_id", user_id)
    account_store.set_value("session", "guest_mode", false)
    account_store.save(ACCOUNT_FILE)
    ClassicData.load_profile_for_identity("user:" + user_id)
    session_username = email.get_slice("@", 0) if email.contains("@") else "PLAYER"
    ClassicData.profile["account_mode"] = "email"
    ClassicData.call("_save_profile")
    return true

func _load_season7_art() -> Texture2D:
    var original_path := "res://assets/season7_loading_art.jpg"
    if ResourceLoader.exists(original_path):
        return load(original_path) as Texture2D
    return load("res://assets/season7_loading_art.svg") as Texture2D

func _background() -> void:
    var bg := ColorRect.new()
    bg.color = DARK
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var art := TextureRect.new()
    art.texture = _load_season7_art()
    art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    art.modulate = Color.WHITE
    add_child(art)

func _clear() -> void:
    for child in get_children():
        child.queue_free()
    content_box = null
    status_label = null

func _show_garena_intro() -> void:
    _clear()
    var black := ColorRect.new()
    black.color = Color.BLACK
    black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(black)
    var title := Label.new()
    title.text = "Private Project"
    title.set_anchors_preset(Control.PRESET_CENTER)
    title.position = Vector2(-330, -65)
    title.size = Vector2(660, 130)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 72)
    title.add_theme_color_override("font_color", Color(0.68, 0.24, 0.95))
    title.add_theme_color_override("font_shadow_color", Color(0.28, 0.06, 0.48, 0.85))
    title.add_theme_constant_override("shadow_offset_x", 2)
    title.add_theme_constant_override("shadow_offset_y", 3)
    add_child(title)
    await get_tree().create_timer(1.8).timeout

func _show_loading(message: String) -> void:
    _clear()
    var art := TextureRect.new()
    art.texture = _load_season7_art()
    art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    add_child(art)
    var shade := ColorRect.new()
    shade.color = Color(0.015, 0.02, 0.03, 0.24)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)
    var sub := Label.new()
    sub.text = message + "\nELITE PASS 7 • STEAMPUNK REVOLUTION • DECEMBER 2018"
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.add_theme_font_size_override("font_size", 18)
    sub.add_theme_color_override("font_color", WHITE)
    sub.anchor_left = 0.08
    sub.anchor_right = 0.92
    sub.anchor_top = 0.84
    sub.anchor_bottom = 0.90
    add_child(sub)
    var bar := ProgressBar.new()
    bar.min_value = 0
    bar.max_value = 100
    bar.value = 0
    bar.show_percentage = true
    bar.anchor_left = 0.06
    bar.anchor_right = 0.94
    bar.anchor_top = 0.925
    bar.anchor_bottom = 0.975
    bar.custom_minimum_size = Vector2(0, 22)
    var fill := StyleBoxFlat.new()
    fill.bg_color = Color(0.88, 0.16, 0.12)
    fill.set_corner_radius_all(3)
    bar.add_theme_stylebox_override("fill", fill)
    var track := StyleBoxFlat.new()
    track.bg_color = Color(0.06, 0.07, 0.09, 0.95)
    track.set_corner_radius_all(3)
    bar.add_theme_stylebox_override("background", track)
    add_child(bar)
    var tween := create_tween()
    tween.tween_property(bar, "value", 100.0, 3.0)
    await tween.finished

func _make_screen(title_text: String, subtitle_text: String = "") -> VBoxContainer:
    _clear()
    _background()
    # Responsive card: the previous fixed 540x570 panel was clipped on
    # landscape phones, hiding the email/password fields and action buttons.
    var card := PanelContainer.new()
    card.anchor_left = 0.08
    card.anchor_right = 0.92
    card.anchor_top = 0.04
    card.anchor_bottom = 0.96
    card.offset_left = 0
    card.offset_right = 0
    card.offset_top = 0
    card.offset_bottom = 0
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.035, 0.045, 0.065, 0.96)
    panel_style.border_color = Color(1.0, 0.68, 0.16, 0.75)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(18)
    card.add_theme_stylebox_override("panel", panel_style)
    add_child(card)
    var margin := MarginContainer.new()
    margin.add_theme_constant_override("margin_left", 18)
    margin.add_theme_constant_override("margin_right", 18)
    margin.add_theme_constant_override("margin_top", 12)
    margin.add_theme_constant_override("margin_bottom", 12)
    card.add_child(margin)
    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    margin.add_child(scroll)
    content_box = VBoxContainer.new()
    content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content_box.add_theme_constant_override("separation", 8)
    scroll.add_child(content_box)
    var title := Label.new()
    title.text = title_text
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 26)
    title.add_theme_color_override("font_color", GOLD)
    content_box.add_child(title)
    if not subtitle_text.is_empty():
        var subtitle := Label.new()
        subtitle.text = subtitle_text
        subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        subtitle.add_theme_font_size_override("font_size", 15)
        subtitle.add_theme_color_override("font_color", MUTED)
        content_box.add_child(subtitle)
    status_label = Label.new()
    status_label.text = ""
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_color_override("font_color", GOLD)
    status_label.add_theme_font_size_override("font_size", 14)
    content_box.add_child(status_label)
    return content_box

func _add_field(placeholder_text: String, secret := false) -> LineEdit:
    var field := LineEdit.new()
    field.placeholder_text = placeholder_text
    field.custom_minimum_size = Vector2(0, 48)
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    if secret:
        field.secret = true
    content_box.add_child(field)
    return field

func _add_button(button_text: String, action: Callable, secondary := false) -> Button:
    var button := Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(0, 48)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    if secondary:
        button.modulate = Color(0.82, 0.86, 0.92)
    content_box.add_child(button)
    return button

func _set_status(message: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = message

func _show_welcome() -> void:
    _make_screen("FREE FIRE CLASSIC", "أهلاً بك في Private Project")
    var enter := _add_button("Private Project", _show_auth_choices)
    enter.custom_minimum_size = Vector2(0, 62)
    enter.add_theme_font_size_override("font_size", 25)
    var enter_style := StyleBoxFlat.new()
    enter_style.bg_color = Color(0.95, 0.31, 0.08)
    enter_style.set_corner_radius_all(10)
    enter.add_theme_stylebox_override("normal", enter_style)
    enter.add_theme_stylebox_override("hover", enter_style)
    var guest := _add_button("اللعب كضيف", _start_guest, true)
    guest.custom_minimum_size = Vector2(0, 40)
    guest.add_theme_font_size_override("font_size", 16)
    _add_button("خروج", func(): get_tree().quit(), true)

func _show_auth_choices() -> void:
    _make_screen("Private Project", "اختار شنوّة تحب تعمل")
    _add_button("تسجيل الدخول", _show_login)
    _add_button("إنشاء حساب", _show_signup, true)
    _add_button("رجوع", _show_welcome, true)

func _show_login() -> void:
    _make_screen("تسجيل الدخول", "ادخل إلى حسابك المحفوظ")
    login_email_input = _add_field("البريد الإلكتروني")
    login_email_input.keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
    login_pass_input = _add_field("كلمة السر", true)
    _add_button("دخول", _do_login)
    _add_button("إنشاء حساب جديد", _show_signup, true)
    _add_button("رجوع", _show_welcome, true)

func _do_login() -> void:
    if auth_busy:
        return
    var email := login_email_input.text.strip_edges()
    var password := login_pass_input.text
    if email.is_empty() or password.is_empty():
        _set_status("اكتب البريد الإلكتروني وكلمة السر.")
        return
    auth_busy = true
    _set_status("جاري التحقق من الحساب...")
    var result: Dictionary = await _auth_request(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password", {"email": email, "password": password})
    auth_busy = false
    if not result.get("ok", false):
        _set_status(str(result.get("error", "فشل تسجيل الدخول.")))
        return
    if not _save_authenticated_session(result.get("data", {}), email):
        _set_status("تم الدخول، لكن لم يصل رمز الجلسة من الخدمة. أعد المحاولة بعد قليل.")
        return
    if bool(ClassicData.profile.get("identity_completed", false)):
        await _show_loading("تم تسجيل الدخول. جاري دخول الردهة...")
        _show_lobby()
    else:
        _show_profile_setup()

func _show_signup() -> void:
    _make_screen("إنشاء حساب", "أنشئ حساباً بالبريد الإلكتروني")
    signup_email_input = _add_field("البريد الإلكتروني")
    signup_email_input.keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
    signup_pass_input = _add_field("كلمة السر (6 أحرف على الأقل)", true)
    _add_button("OK • إنشاء الحساب", _do_signup)
    _add_button("لدي حساب بالفعل", _show_login, true)
    _add_button("رجوع", _show_welcome, true)

func _do_signup() -> void:
    if auth_busy:
        return
    var email := signup_email_input.text.strip_edges()
    var password := signup_pass_input.text
    if email.is_empty() or password.length() < 6:
        _set_status("اكتب بريداً صحيحاً وكلمة سر من 6 أحرف على الأقل.")
        return
    auth_busy = true
    _set_status("جاري إنشاء الحساب وإرسال رسالة تأكيد إلى Gmail...")
    var result: Dictionary = await _auth_request(HTTPClient.METHOD_POST, "/auth/v1/signup", {"email": email, "password": password})
    auth_busy = false
    if not result.get("ok", false):
        _set_status(str(result.get("error", "تعذّر إنشاء الحساب.")))
        return
    var signup_data: Dictionary = result.get("data", {})
    var user_data: Dictionary = signup_data.get("user", {}) if signup_data.get("user", {}) is Dictionary else {}
    var identities: Array = user_data.get("identities", []) if user_data.get("identities", []) is Array else []
    if user_data.is_empty() or (user_data.has("id") and identities.is_empty()):
        _set_status("هذا البريد مسجّل من قبل. جرّب تسجيل الدخول أو استعمل بريداً آخر.")
        return
    account_store.set_value("pending", "email", email)
    account_store.save(ACCOUNT_FILE)
    _show_signup_pending(email)

func _show_signup_pending(email: String) -> void:
    _make_screen("تحقّق من بريدك الإلكتروني", "بعثنا طلب تأكيد الحساب إلى:\n" + email)
    var note := Label.new()
    note.text = "افتح رسالة Supabase في Gmail واضغط رابط التأكيد. بعد التأكيد ارجع للتطبيق وسجّل الدخول بنفس الإيميل وكلمة السر."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_color_override("font_color", WHITE)
    content_box.add_child(note)
    _add_button("تم تأكيد البريد — تسجيل الدخول", _show_login)
    _add_button("إعادة إرسال رسالة التأكيد", _resend_signup_confirmation, true)
    _add_button("رجوع", _show_welcome, true)

func _resend_signup_confirmation() -> void:
    if auth_busy:
        return
    var email := str(account_store.get_value("pending", "email", "")).strip_edges()
    if email.is_empty():
        _set_status("اكتب بريدك من جديد في صفحة إنشاء الحساب.")
        return
    auth_busy = true
    _set_status("جاري إعادة إرسال رسالة التأكيد...")
    var result: Dictionary = await _auth_request(HTTPClient.METHOD_POST, "/auth/v1/resend", {"type": "signup", "email": email})
    auth_busy = false
    if result.get("ok", false):
        _set_status("تم قبول طلب الإرسال. تفقد صندوق الوارد والرسائل غير المرغوب فيها.")
    else:
        _set_status(_friendly_auth_error(result))

func _friendly_auth_error(result: Dictionary) -> String:
    var raw := str(result.get("error", ""))
    var lower := raw.to_lower()
    if lower.contains("email_address_not_authorized"):
        return "Supabase حالياً يسمح بالإرسال فقط إلى عناوين أعضاء المشروع. يلزم إعداد SMTP خاص لإرسال الرسائل إلى بقية عناوين Gmail."
    if lower.contains("over_email_send_rate_limit") or lower.contains("rate limit"):
        return "تجاوز المشروع حد إرسال الرسائل. استنّى قبل إعادة المحاولة أو اضبط SMTP خاصاً."
    if lower.contains("user_already_exists") or lower.contains("already registered"):
        return "هذا البريد عنده حساب بالفعل. استعمل صفحة تسجيل الدخول."
    if lower.contains("email not confirmed"):
        return "مازال البريد غير مؤكّد. افتح رسالة التأكيد أولاً."
    return raw if not raw.is_empty() else "تعذّر إتمام العملية. تحقّق من الإنترنت وإعدادات Auth."

func _show_verify() -> void:
    _make_screen("تأكيد البريد الإلكتروني", "اكتب كود التحقق الذي وصلك في رسالة البريد")
    verify_code_input = _add_field("كود التحقق")
    verify_code_input.max_length = 8
    verify_code_input.keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
    _add_button("تأكيد الحساب", _do_verify)
    _add_button("رجوع", _show_signup, true)

func _do_verify() -> void:
    if auth_busy:
        return
    var email := str(account_store.get_value("pending", "email", ""))
    var token := verify_code_input.text.strip_edges()
    if email.is_empty() or token.is_empty():
        _set_status("اكتب كود التحقق أولاً.")
        return
    auth_busy = true
    _set_status("جاري تأكيد البريد...")
    var result: Dictionary = await _auth_request(HTTPClient.METHOD_POST, "/auth/v1/verify", {"email": email, "token": token, "type": "signup"})
    auth_busy = false
    if not result.get("ok", false):
        _set_status(str(result.get("error", "كود التحقق غير صحيح أو انتهت صلاحيته.")))
        return
    if not _save_authenticated_session(result.get("data", {}), email):
        _show_login()
        _set_status("تم تأكيد البريد. سجّل الدخول الآن لإكمال إنشاء اللاعب.")
        return
    account_store.erase_section("pending")
    account_store.save(ACCOUNT_FILE)
    _show_profile_setup()

func _start_guest() -> void:
    var guest_id := str(account_store.get_value("session", "guest_id", ""))
    if guest_id.is_empty():
        guest_id = Crypto.new().generate_random_bytes(16).hex_encode()
    account_store.set_value("session", "guest_mode", true)
    account_store.set_value("session", "guest_id", guest_id)
    account_store.set_value("session", "refresh_token", "")
    account_store.set_value("session", "email", "")
    account_store.save(ACCOUNT_FILE)
    ClassicData.load_profile_for_identity("guest:" + guest_id)
    ClassicData.profile["account_mode"] = "guest"
    ClassicData.call("_save_profile")
    session_username = str(ClassicData.profile.get("display_name", "GUEST"))
    _show_profile_setup()

func _show_profile_setup() -> void:
    _make_screen("إنشاء اللاعب", "اختر اسمك وشخصيتك قبل دخول اللعبة")
    profile_name_input = _add_field("اسم اللاعب")
    gender_option = OptionButton.new()
    gender_option.custom_minimum_size = Vector2(0, 48)
    gender_option.add_item("ذكر")
    gender_option.add_item("أنثى")
    content_box.add_child(gender_option)
    _add_button("START", _finish_profile)
    if str(ClassicData.profile.get("account_mode", "")) == "guest":
        _add_button("العودة لشاشة الدخول", _show_welcome, true)

func _finish_profile() -> void:
    var player_name := profile_name_input.text.strip_edges()
    if player_name.length() < 3 or player_name.length() > 18:
        _set_status("اسم اللاعب يجب أن يكون بين 3 و18 حرفاً.")
        return
    ClassicData.profile["display_name"] = player_name
    ClassicData.profile["gender"] = "female" if gender_option.selected == 1 else "male"
    ClassicData.profile["identity_completed"] = true
    ClassicData.call("_save_profile")
    session_username = player_name
    await _show_loading("جاري تجهيز الردهة...")
    _show_lobby()

func _show_lobby() -> void:
    _clear()
    var bg := TextureRect.new()
    bg.texture = load("res://assets/classic_lobby_background.svg")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    add_child(bg)

    var shade := ColorRect.new()
    shade.color = Color(0.015, 0.025, 0.035, 0.16)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)

    # Center stage: keep the 3D player as the main focus, like the reference lobby.
    _make_3d_character_preview()

    # Top player strip: avatar/name/level and currencies.
    var top := PanelContainer.new()
    top.anchor_left = 0.025
    top.anchor_right = 0.975
    top.anchor_top = 0.015
    top.anchor_bottom = 0.105
    var top_style := StyleBoxFlat.new()
    top_style.bg_color = Color(0.035, 0.045, 0.055, 0.86)
    top_style.border_color = Color(0.70, 0.62, 0.45, 0.65)
    top_style.set_border_width_all(1)
    top_style.set_corner_radius_all(5)
    top.add_theme_stylebox_override("panel", top_style)
    add_child(top)

    var top_row := HBoxContainer.new()
    top_row.add_theme_constant_override("separation", 12)
    top.add_child(top_row)

    var player_tag := Label.new()
    player_tag.text = "👤  " + str(ClassicData.profile.get("display_name", session_username)) + "   •   LV.1"
    player_tag.add_theme_font_size_override("font_size", 17)
    player_tag.add_theme_color_override("font_color", WHITE)
    player_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(player_tag)

    var coins := Label.new()
    coins.text = "🟡  4640"
    coins.add_theme_font_size_override("font_size", 17)
    coins.add_theme_color_override("font_color", Color(1.0, 0.82, 0.30))
    top_row.add_child(coins)

    var diamonds := Label.new()
    diamonds.text = "💎  130"
    diamonds.add_theme_font_size_override("font_size", 17)
    diamonds.add_theme_color_override("font_color", Color(0.40, 0.82, 1.0))
    top_row.add_child(diamonds)

    var brand := Label.new()
    brand.text = "FREE FIRE CLASSIC"
    brand.add_theme_font_size_override("font_size", 19)
    brand.add_theme_color_override("font_color", WHITE)
    top_row.add_child(brand)

    # Left vertical menu, matching the reference order and visual hierarchy.
    var left_menu := VBoxContainer.new()
    left_menu.anchor_left = 0.025
    left_menu.anchor_right = 0.16
    left_menu.anchor_top = 0.30
    left_menu.anchor_bottom = 0.86
    left_menu.add_theme_constant_override("separation", 5)
    add_child(left_menu)
    _lobby_menu_button(left_menu, "STORE", func(): _set_status("المتجر قيد التجهيز."))
    _lobby_menu_button(left_menu, "LUCK ROYALE", func(): _set_status("Luck Royale قيد التجهيز."))
    _lobby_menu_button(left_menu, "CHARACTER", func(): _set_status("واجهة الشخصية قيد الربط."))
    _lobby_menu_button(left_menu, "VAULT", func(): _set_status("الخزنة قيد التجهيز."))
    _lobby_menu_button(left_menu, "PET", func(): _set_status("قسم الحيوانات الأليفة قيد التجهيز."))
    _lobby_menu_button(left_menu, "COLLECTION", func(): _set_status("المجموعة قيد التجهيز."))

    # Fire Pass feature tile above the lower-left corner.
    var pass_button := Button.new()
    pass_button.text = "FIRE PASS 7"
    pass_button.anchor_left = 0.19
    pass_button.anchor_right = 0.34
    pass_button.anchor_top = 0.54
    pass_button.anchor_bottom = 0.64
    pass_button.add_theme_font_size_override("font_size", 19)
    pass_button.add_theme_color_override("font_color", Color(1.0, 0.88, 0.68))
    var pass_style := StyleBoxFlat.new()
    pass_style.bg_color = Color(0.12, 0.075, 0.045, 0.88)
    pass_style.border_color = Color(0.95, 0.61, 0.20, 0.9)
    pass_style.set_border_width_all(2)
    pass_style.set_corner_radius_all(5)
    pass_button.add_theme_stylebox_override("normal", pass_style)
    pass_button.add_theme_stylebox_override("hover", pass_style)
    pass_button.pressed.connect(func(): _set_status("صورة ومحتوى الفايرباس السابع الأصليّان لم تتم إضافتهما بعد."))
    add_child(pass_button)

    # Right-side classic mode selector and quick-access icons.
    var mode := Button.new()
    mode.text = "CLASSIC\nBERMUDA  ▾"
    mode.anchor_left = 0.80
    mode.anchor_right = 0.975
    mode.anchor_top = 0.12
    mode.anchor_bottom = 0.235
    mode.add_theme_font_size_override("font_size", 18)
    mode.add_theme_color_override("font_color", WHITE)
    var mode_style := StyleBoxFlat.new()
    mode_style.bg_color = Color(0.93, 0.91, 0.85, 0.94)
    mode_style.border_color = Color(0.20, 0.20, 0.20, 0.7)
    mode_style.set_border_width_all(1)
    mode_style.set_corner_radius_all(4)
    mode.add_theme_stylebox_override("normal", mode_style)
    mode.add_theme_stylebox_override("hover", mode_style)
    mode.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
    mode.pressed.connect(func(): _set_status("اختيار الخرائط والأوضاع قيد التجهيز."))
    add_child(mode)

    var quick := VBoxContainer.new()
    quick.anchor_left = 0.94
    quick.anchor_right = 0.985
    quick.anchor_top = 0.29
    quick.anchor_bottom = 0.66
    quick.add_theme_constant_override("separation", 7)
    add_child(quick)
    _lobby_menu_button(quick, "FRIENDS", func(): _set_status("قائمة الأصدقاء قيد الربط."))
    _lobby_menu_button(quick, "RANK", func(): _set_status("الترتيب قيد التطوير."))
    _lobby_menu_button(quick, "EVENTS", func(): _set_status("الفعاليات قيد التطوير."))

    # Bottom-right launch button, aligned like the supplied reference.
    var start_btn := Button.new()
    start_btn.text = "START"
    start_btn.anchor_left = 0.75
    start_btn.anchor_right = 0.985
    start_btn.anchor_top = 0.865
    start_btn.anchor_bottom = 0.99
    start_btn.add_theme_font_size_override("font_size", 34)
    start_btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
    var start_style := StyleBoxFlat.new()
    start_style.bg_color = Color(0.91, 0.57, 0.12, 0.98)
    start_style.set_corner_radius_all(3)
    start_btn.add_theme_stylebox_override("normal", start_style)
    start_btn.add_theme_stylebox_override("hover", start_style)
    start_btn.pressed.connect(_notify_training_pending)
    add_child(start_btn)

    # Small bottom utility controls and a non-blocking status line.
    var utility := HBoxContainer.new()
    utility.anchor_left = 0.19
    utility.anchor_right = 0.52
    utility.anchor_top = 0.90
    utility.anchor_bottom = 0.98
    utility.add_theme_constant_override("separation", 8)
    add_child(utility)
    _lobby_menu_button(utility, "الإعدادات", _show_settings)
    _lobby_menu_button(utility, "خروج", _logout)

    var status := Label.new()
    status.text = "Free Fire Classic"
    status.anchor_left = 0.34
    status.anchor_right = 0.70
    status.anchor_top = 0.82
    status.anchor_bottom = 0.88
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status.add_theme_font_size_override("font_size", 13)
    status.add_theme_color_override("font_color", WHITE)
    add_child(status)
    status_label = status

func _notify_training_pending() -> void:
    _set_status("ساحة التدريب لم تجهز بعد. بقيت في اللوبي حتى لا تظهر شاشة الاختبار القديمة.")

func _make_3d_character_preview() -> void:
    var holder := SubViewportContainer.new()
    holder.anchor_left = 0.27
    holder.anchor_right = 0.70
    holder.anchor_top = 0.16
    holder.anchor_bottom = 0.88
    holder.stretch = true
    holder.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(holder)
    var viewport := SubViewport.new()
    viewport.size = Vector2i(520, 620)
    viewport.transparent_bg = true
    viewport.world_3d = World3D.new()
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    holder.add_child(viewport)
    var stage := Node3D.new()
    viewport.add_child(stage)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 1.25, 4.8)
    camera.look_at(Vector3(0, 1.05, 0))
    camera.fov = 34.0
    stage.add_child(camera)
    camera.current = true
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-28, -35, 0)
    light.light_energy = 1.35
    stage.add_child(light)
    var fill := OmniLight3D.new()
    fill.position = Vector3(1.8, 2.1, 2.5)
    fill.light_energy = 0.65
    fill.omni_range = 8.0
    stage.add_child(fill)
    var avatar := Node3D.new()
    avatar.name = "Adam_3D"
    avatar.set_script(load("res://scripts/lobby/adam_character.gd"))
    stage.add_child(avatar)
    var loaded := bool(avatar.call("load_character"))
    if not loaded:
        var warning := Label.new()
        warning.text = str(avatar.get("load_status"))
        warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        warning.anchor_left = 0.2
        warning.anchor_right = 0.8
        warning.anchor_top = 0.72
        warning.anchor_bottom = 0.80
        add_child(warning)
    holder.gui_input.connect(Callable(avatar, "handle_preview_input"))
    var turn := create_tween().set_loops()
    turn.tween_property(avatar, "rotation:y", TAU, 8.0).from(0.0)

func _preview_capsule(parent: Node3D, node_name: String, pos: Vector3, scale_value: Vector3, material: Material) -> void:
    var mesh_node := MeshInstance3D.new()
    mesh_node.name = node_name
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.8
    mesh_node.mesh = mesh
    mesh_node.position = pos
    mesh_node.scale = scale_value
    mesh_node.material_override = material
    parent.add_child(mesh_node)

func _preview_sphere(parent: Node3D, node_name: String, pos: Vector3, scale_value: Vector3, material: Material) -> void:
    var mesh_node := MeshInstance3D.new()
    mesh_node.name = node_name
    mesh_node.mesh = SphereMesh.new()
    mesh_node.position = pos
    mesh_node.scale = scale_value
    mesh_node.material_override = material
    parent.add_child(mesh_node)

func _preview_box(parent: Node3D, node_name: String, pos: Vector3, scale_value: Vector3, material: Material) -> void:
    var mesh_node := MeshInstance3D.new()
    mesh_node.name = node_name
    mesh_node.mesh = BoxMesh.new()
    mesh_node.position = pos
    mesh_node.scale = scale_value
    mesh_node.material_override = material
    parent.add_child(mesh_node)

func _lobby_menu_button(parent: Control, caption: String, action: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(0, 42)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 17)
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.025, 0.045, 0.065, 0.86)
    normal.border_color = Color(0.72, 0.58, 0.36, 0.72)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(7)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", normal)
    button.add_theme_color_override("font_color", WHITE)
    button.pressed.connect(action)
    parent.add_child(button)

func _show_settings() -> void:
    _make_screen("الإعدادات", "إعدادات أساسية محفوظة على الجهاز")
    _add_button("الجودة: " + str(ClassicData.get_setting("graphics_quality", "low")), func():
        var next_quality := "medium" if ClassicData.get_setting("graphics_quality", "low") == "low" else "low"
        ClassicData.set_setting("graphics_quality", next_quality)
        _show_settings()
    )
    _add_button("حد الإطارات: " + str(ClassicData.get_setting("fps_limit", 30)), func():
        var next_fps := 60 if int(ClassicData.get_setting("fps_limit", 30)) == 30 else 30
        ClassicData.set_setting("fps_limit", next_fps)
        Engine.max_fps = next_fps
        _show_settings()
    )
    _add_button("رجوع إلى الردهة", _show_lobby, true)

func _logout() -> void:
    account_store.erase_section("session")
    account_store.save(ACCOUNT_FILE)
    _show_welcome()
