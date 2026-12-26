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
    await _show_loading()
    var restored := await _restore_session()
    if restored:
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

func _show_loading() -> void:
    _clear()
    _background()
    _panel(self, Vector2(350, 500), Vector2(580, 112), Color(0.02, 0.025, 0.03, 0.94), GOLD)
    _label(self, "FREE FIRE CLASSIC", Vector2(390, 510), Vector2(500, 38), 25, GOLD, true)
    _label(self, "جاري تجهيز اللوبي..." if not english else "LOADING LOBBY...", Vector2(390, 548), Vector2(500, 24), 14, WHITE, true)
    var bar := ProgressBar.new()
    bar.position = Vector2(410, 580)
    bar.size = Vector2(460, 14)
    bar.min_value = 0
    bar.max_value = 100
    bar.value = 0
    bar.show_percentage = false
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
    tween.tween_property(bar, "value", 100.0, 1.1)
    await tween.finished

func _label(parent: Node, value: String, pos: Vector2, box_size: Vector2, font_size: int, color: Color, centered := false) -> Label:
    var item := Label.new()
    item.text = value
    item.position = pos
    item.size = box_size
    item.add_theme_font_size_override("font_size", font_size)
    item.add_theme_color_override("font_color", color)
    item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
    item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    item.text_direction = Control.TEXT_DIRECTION_AUTO
    parent.add_child(item)
    return item

func _panel(parent: Node, pos: Vector2, box_size: Vector2, color: Color, border := Color(0.50, 0.34, 0.14)) -> Panel:
    var item := Panel.new()
    item.position = pos
    item.size = box_size
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(5)
    item.add_theme_stylebox_override("panel", style)
    parent.add_child(item)
    return item

func _button(parent: Node, value: String, pos: Vector2, box_size: Vector2, callback: Callable, primary := false) -> Button:
    var item := Button.new()
    item.text = value
    item.position = pos
    item.size = box_size
    item.add_theme_font_size_override("font_size", 19 if primary else 16)
    item.add_theme_color_override("font_color", Color(0.10, 0.09, 0.07) if primary else WHITE)
    var normal := StyleBoxFlat.new()
    normal.bg_color = GOLD if primary else Color(0.055, 0.065, 0.075, 0.94)
    normal.border_color = Color(1.0, 0.84, 0.45) if primary else Color(0.35, 0.39, 0.42)
    normal.set_border_width_all(2 if primary else 1)
    normal.set_corner_radius_all(4)
    item.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color(1.0, 0.80, 0.36) if primary else Color(0.16, 0.19, 0.22)
    item.add_theme_stylebox_override("hover", hover)
    item.pressed.connect(callback)
    parent.add_child(item)
    return item

func _clear() -> void:
    for child in get_children():
        child.queue_free()
    page_panel = null

func _background() -> void:
    var bg := ColorRect.new()
    bg.color = Color(0.035, 0.045, 0.055)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var sky := ColorRect.new()
    sky.position = Vector2.ZERO
    sky.size = Vector2(1280, 455)
    sky.color = Color(0.17, 0.12, 0.095)
    add_child(sky)
    var distant := ColorRect.new()
    distant.position = Vector2(0, 365)
    distant.size = Vector2(1280, 145)
    distant.color = Color(0.105, 0.105, 0.095)
    add_child(distant)
    var ground := ColorRect.new()
    ground.position = Vector2(0, 500)
    ground.size = Vector2(1280, 220)
    ground.color = Color(0.055, 0.065, 0.06)
    add_child(ground)

func _show_welcome() -> void:
    current_page = "welcome"
    _clear()
    _background()
    _label(self, "FREE FIRE CLASSIC", Vector2(400, 120), Vector2(480, 70), 38, GOLD, true)
    _label(self, "2018-INSPIRED FAN PROJECT", Vector2(430, 184), Vector2(420, 30), 16, WHITE, true)
    _label(self, "واجهة كلاسيكية تجريبية", Vector2(430, 220), Vector2(420, 30), 18, MUTED, true)
    _panel(self, Vector2(430, 300), Vector2(420, 220), Color(0.025, 0.03, 0.035, 0.92), GOLD)
    _label(self, "مرحباً بعودتك" if not english else "WELCOME BACK", Vector2(455, 320), Vector2(370, 45), 25, WHITE, true)
    _label(self, "اضغط START للمتابعة" if not english else "PRESS START TO CONTINUE", Vector2(455, 375), Vector2(370, 32), 16, MUTED, true)
    _button(self, "START  ▶", Vector2(490, 430), Vector2(300, 65), Callable(self, "_show_login_choices"), true)
    _bottom_language_bar()

func _bottom_language_bar() -> void:
    _panel(self, Vector2(0, 660), Vector2(1280, 60), Color(0.02, 0.025, 0.03, 0.95), Color(0.20, 0.22, 0.24))
    _label(self, "اللغة" if not english else "LANGUAGE", Vector2(30, 670), Vector2(100, 36), 15, MUTED)
    _button(self, "العربية", Vector2(145, 670), Vector2(120, 38), Callable(self, "_set_language").bind(false))
    _button(self, "English", Vector2(275, 670), Vector2(120, 38), Callable(self, "_set_language").bind(true))
    _label(self, "CLASSIC FAN PROJECT", Vector2(900, 670), Vector2(330, 36), 12, MUTED, true)

func _set_language(use_english: bool) -> void:
    english = use_english
    if current_page == "welcome":
        _show_welcome()
    elif current_page == "choices":
        _show_login_choices()
    elif current_page == "login":
        _show_login()
    elif current_page == "signup":
        _show_signup()
    else:
        _show_lobby()

func _show_login_choices() -> void:
    current_page = "choices"
    _clear()
    _background()
    _panel(self, Vector2(390, 145), Vector2(500, 390), Color(0.025, 0.03, 0.035, 0.96), GOLD)
    _label(self, "تسجيل الدخول" if not english else "SIGN IN", Vector2(425, 165), Vector2(430, 48), 27, GOLD, true)
    _label(self, "اختر طريقة الدخول" if not english else "CHOOSE HOW TO ENTER", Vector2(425, 220), Vector2(430, 30), 16, MUTED, true)
    _button(self, "ضيف / Guest", Vector2(475, 275), Vector2(330, 55), Callable(self, "_show_lobby"))
    _button(self, "تسجيل بحساب" if not english else "LOGIN WITH ACCOUNT", Vector2(475, 340), Vector2(330, 55), Callable(self, "_show_login"))
    _button(self, "إنشاء حساب جديد" if not english else "CREATE ACCOUNT", Vector2(475, 405), Vector2(330, 55), Callable(self, "_show_signup"), true)
    _button(self, "رجوع" if not english else "BACK", Vector2(540, 465), Vector2(200, 42), Callable(self, "_show_welcome"))
    _bottom_language_bar()

func _show_login() -> void:
    current_page = "login"
    _clear()
    _background()
    _panel(self, Vector2(390, 120), Vector2(500, 430), Color(0.025, 0.03, 0.035, 0.96), GOLD)
    _label(self, "تسجيل الدخول" if not english else "ACCOUNT LOGIN", Vector2(425, 140), Vector2(430, 45), 26, GOLD, true)
    _label(self, "البريد الإلكتروني" if not english else "EMAIL", Vector2(445, 205), Vector2(390, 30), 15, WHITE)
    var email := LineEdit.new()
    email.position = Vector2(445, 240)
    email.size = Vector2(390, 48)
    email.placeholder_text = "name@example.com"
    email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
    _style_input(email)
    add_child(email)
    login_email_input = email
    _label(self, "كلمة السر" if not english else "PASSWORD", Vector2(445, 305), Vector2(390, 30), 15, WHITE)
    var pass := LineEdit.new()
    pass.position = Vector2(445, 340)
    pass.size = Vector2(390, 48)
    pass.placeholder_text = "Password"
    pass.secret = true
    _style_input(pass)
    add_child(pass)
    login_pass_input = pass
    _button(self, "دخول" if not english else "LOGIN", Vector2(475, 405), Vector2(330, 55), Callable(self, "_login_account"), true)
    _button(self, "إنشاء حساب" if not english else "CREATE ACCOUNT", Vector2(475, 470), Vector2(330, 42), Callable(self, "_show_signup"))
    _button(self, "رجوع" if not english else "BACK", Vector2(540, 520), Vector2(200, 36), Callable(self, "_show_login_choices"))
    _bottom_language_bar()

func _show_signup() -> void:
    current_page = "signup"
    _clear()
    _background()
    _panel(self, Vector2(390, 95), Vector2(500, 485), Color(0.025, 0.03, 0.035, 0.96), GOLD)
    _label(self, "إنشاء حساب جديد" if not english else "CREATE ACCOUNT", Vector2(425, 115), Vector2(430, 45), 26, GOLD, true)
    var fields := ["البريد الإلكتروني" if not english else "EMAIL", "كلمة السر" if not english else "PASSWORD", "تأكيد كلمة السر" if not english else "CONFIRM PASSWORD"]
    var y := 185
    for i in range(fields.size()):
        _label(self, fields[i], Vector2(445, y), Vector2(390, 25), 14, WHITE)
        var input := LineEdit.new()
        input.position = Vector2(445, y + 28)
        input.size = Vector2(390, 42)
        input.placeholder_text = "name@example.com" if i == 0 else fields[i]
        if i == 0:
            input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
            signup_email_input = input
        else:
            input.secret = true
        if i == 1:
            signup_pass_input = input
        elif i == 2:
            signup_confirm_input = input
        _style_input(input)
        add_child(input)
        y += 105
    _button(self, "إنشاء الحساب" if not english else "CREATE", Vector2(475, 510), Vector2(330, 50), Callable(self, "_create_account"), true)
    _button(self, "رجوع" if not english else "BACK", Vector2(540, 565), Vector2(200, 32), Callable(self, "_show_login_choices"))
    _bottom_language_bar()

func _style_input(input: LineEdit) -> void:
    input.add_theme_color_override("font_color", WHITE)
    input.add_theme_color_override("font_placeholder_color", MUTED)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.10, 0.11, 0.12)
    style.border_color = Color(0.35, 0.37, 0.39)
    style.set_border_width_all(1)
    style.set_corner_radius_all(4)
    input.add_theme_stylebox_override("normal", style)
    input.add_theme_stylebox_override("focus", style)

func _show_lobby() -> void:
    current_page = "lobby"
    _clear()
    _background()
    _build_lobby_world()
    # 2018-inspired HUD: player card and currencies across the top.
    _panel(self, Vector2(14, 12), Vector2(1252, 66), Color(0.025, 0.03, 0.035, 0.88))
    _panel(self, Vector2(24, 19), Vector2(48, 48), Color(0.22, 0.19, 0.14), GOLD)
    _label(self, "1", Vector2(24, 21), Vector2(48, 42), 23, GOLD, true)
    _label(self, session_username.to_upper(), Vector2(82, 18), Vector2(245, 28), 17, WHITE)
    _label(self, "LV. 1  •  0/100", Vector2(82, 44), Vector2(245, 20), 12, MUTED)
    _panel(self, Vector2(850, 24), Vector2(112, 38), Color(0.10, 0.10, 0.09, 0.96), GOLD)
    _label(self, "◈  0", Vector2(854, 24), Vector2(104, 38), 16, GOLD, true)
    _panel(self, Vector2(972, 24), Vector2(112, 38), Color(0.10, 0.10, 0.09, 0.96), GOLD)
    _label(self, "◆  0", Vector2(976, 24), Vector2(104, 38), 16, WHITE, true)
    _button(self, "⚙", Vector2(1098, 20), Vector2(54, 48), Callable(self, "_open_settings"))
    _button(self, "✉", Vector2(1158, 20), Vector2(42, 48), Callable(self, "_open_inbox"))
    _button(self, "⋮", Vector2(1206, 20), Vector2(42, 48), Callable(self, "_open_more"))
    # Left-side classic lobby shortcuts.
    var menu := _panel(self, Vector2(20, 112), Vector2(190, 360), Color(0.025, 0.03, 0.035, 0.84))
    _label(menu, "القائمة" if not english else "MENU", Vector2(8, 7), Vector2(174, 28), 16, GOLD, true)
    var names := ["المتجر", "الخزانة", "المظهر", "العتاد", "الحيوانات"]
    var en := ["STORE", "VAULT", "WARDROBE", "LOADOUT", "PET"]
    for i in range(names.size()):
        _button(menu, names[i] if not english else en[i], Vector2(10, 42 + i * 60), Vector2(170, 49), Callable(self, "_open_menu_page").bind(names[i]))
    # Right-side event/news shortcuts.
    _button(self, "الأحداث" if not english else "EVENTS", Vector2(1080, 112), Vector2(168, 46), Callable(self, "_open_menu_page").bind("الأحداث"))
    _button(self, "الأخبار" if not english else "NEWS", Vector2(1080, 166), Vector2(168, 46), Callable(self, "_open_menu_page").bind("الأخبار"))
    # Safe character emotes for the classic lobby prototype.
    _button(self, "تحية" if not english else "WAVE", Vector2(20, 485), Vector2(90, 42), Callable(self, "_play_wave"))
    _button(self, "رقصة" if not english else "DANCE", Vector2(118, 485), Vector2(92, 42), Callable(self, "_play_dance"), true)
    _button(self, "وقفة" if not english else "IDLE", Vector2(20, 533), Vector2(190, 38), Callable(self, "_reset_pose"))
    # Bottom mode selector and large orange START button.
    _panel(self, Vector2(875, 510), Vector2(370, 150), Color(0.025, 0.03, 0.035, 0.90), GOLD)
    _label(self, "اختيار النمط" if not english else "MODE SELECT", Vector2(895, 518), Vector2(330, 26), 16, GOLD, true)
    _button(self, "SOLO   ▾", Vector2(900, 550), Vector2(150, 40), Callable(self, "_cycle_mode"))
    _button(self, "خريطة كلاسيكية" if not english else "CLASSIC MAP", Vector2(1060, 550), Vector2(165, 40), Callable(self, "_cycle_mode"))
    _button(self, "START  ▶", Vector2(900, 598), Vector2(325, 52), Callable(self, "_start_placeholder"), true)
    _button(self, "تسجيل خروج" if not english else "LOG OUT", Vector2(20, 625), Vector2(150, 38), Callable(self, "_logout"))


# A lightweight original 3D mountain lobby scene. It uses Godot meshes and lighting;
# it is not a ripped Garena model or a claim of exact original game assets.
func _mat(color: Color, roughness := 0.86) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _mesh_node(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.material_override = material
    n.position = pos
    parent.add_child(n)
    return n

func _build_lobby_world() -> void:
    _lobby_arm_nodes.clear()
    _lobby_leg_nodes.clear()
    _lobby_anim = "idle"
    var holder := SubViewportContainer.new()
    holder.position = Vector2(205, 82)
    holder.size = Vector2(860, 565)
    holder.stretch = true
    holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(holder)
    var view := SubViewport.new()
    view.size = Vector2i(860, 565)
    view.transparent_bg = true
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    holder.add_child(view)
    var world := Node3D.new()
    view.add_child(world)
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.20, 0.28)
    sky_mat.sky_horizon_color = Color(0.78, 0.55, 0.34)
    sky_mat.ground_bottom_color = Color(0.10, 0.12, 0.11)
    sky_mat.ground_horizon_color = Color(0.42, 0.34, 0.25)
    sky.sky_material = sky_mat
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.58, 0.58, 0.62)
    environment.ambient_light_energy = 0.65
    env.environment = environment
    world.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-38, -28, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    world.add_child(sun)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 3.4, 9.6)
    camera.look_at(Vector3(0, 1.35, 0), Vector3.UP)
    camera.fov = 42.0
    world.add_child(camera)
    camera.current = true
    var terrain := PlaneMesh.new()
    terrain.size = Vector2(28, 22)
    _mesh_node(world, terrain, _mat(Color(0.20, 0.22, 0.17)), Vector3(0, -0.12, -2))
    # Layered mountain ridges behind the character.
    for i in range(7):
        var ridge := SphereMesh.new()
        ridge.radius = 1.0
        ridge.height = 2.0
        ridge.radial_segments = 18
        ridge.rings = 10
        var ridge_node := _mesh_node(world, ridge, _mat(Color(0.20 + i * 0.012, 0.22 + i * 0.008, 0.21)), Vector3(-7.0 + i * 2.25, 1.0 + (i % 3) * 0.32, -7.0 - (i % 2)))
        ridge_node.scale = Vector3(2.1, 3.2 + (i % 3) * 0.55, 0.8)
    # Rocky foreground platform.
    var platform := CylinderMesh.new()
    platform.top_radius = 3.0
    platform.bottom_radius = 3.5
    platform.height = 0.38
    platform.radial_segments = 48
    _mesh_node(world, platform, _mat(Color(0.25, 0.24, 0.20)), Vector3(0, 0.05, 0))
    # A stylized full-height 3D survivor mannequin, assembled from rounded meshes.
    var actor := Node3D.new()
    actor.name = "LobbyCharacter"
    actor.position = Vector3(0, 0.28, 0.0)
    world.add_child(actor)
    var dark := _mat(Color(0.075, 0.095, 0.11))
    var jacket := _mat(Color(0.20, 0.25, 0.28))
    var skin := _mat(Color(0.62, 0.43, 0.31))
    var pants := _mat(Color(0.12, 0.14, 0.15))
    var boots := _mat(Color(0.045, 0.05, 0.055))
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.34
    torso_mesh.height = 1.12
    _mesh_node(actor, torso_mesh, jacket, Vector3(0, 1.35, 0))
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.235
    _mesh_node(actor, head_mesh, skin, Vector3(0, 2.12, 0))
    var hair_mesh := SphereMesh.new()
    hair_mesh.radius = 0.24
    var hair := _mesh_node(actor, hair_mesh, dark, Vector3(0, 2.24, -0.015))
    hair.scale = Vector3(1.0, 0.48, 1.0)
    for side in [-1.0, 1.0]:
        var leg := CapsuleMesh.new()
        leg.radius = 0.145
        leg.height = 0.92
        var leg_node := _mesh_node(actor, leg, pants, Vector3(side * 0.19, 0.48, 0))
        _lobby_leg_nodes.append({"node": leg_node, "side": side})
        var boot := BoxMesh.new()
        boot.size = Vector3(0.28, 0.16, 0.42)
        _mesh_node(actor, boot, boots, Vector3(side * 0.19, 0.12, -0.07))
        var arm := CapsuleMesh.new()
        arm.radius = 0.12
        arm.height = 0.82
        var arm_node := _mesh_node(actor, arm, jacket, Vector3(side * 0.43, 1.40, 0))
        arm_node.rotation.z = side * -0.22
        _lobby_arm_nodes.append({"node": arm_node, "side": side})
        var hand := SphereMesh.new()
        hand.radius = 0.12
        _mesh_node(actor, hand, skin, Vector3(side * 0.49, 0.94, 0))
    var belt := TorusMesh.new()
    belt.inner_radius = 0.25
    belt.outer_radius = 0.34
    belt.rings = 8
    belt.ring_segments = 24
    var belt_node := _mesh_node(actor, belt, dark, Vector3(0, 1.02, 0))
    belt_node.rotation.x = PI / 2.0
    # Warm side lights and a soft circular shadow.
    var rim := OmniLight3D.new()
    rim.position = Vector3(-3, 3.2, 2.5)
    rim.light_color = Color(1.0, 0.62, 0.34)
    rim.light_energy = 1.5
    rim.omni_range = 9.0
    world.add_child(rim)
    var shadow_mesh := CylinderMesh.new()
    shadow_mesh.top_radius = 0.75
    shadow_mesh.bottom_radius = 0.82
    shadow_mesh.height = 0.025
    _mesh_node(world, shadow_mesh, _mat(Color(0.025, 0.025, 0.022)), Vector3(0, 0.27, 0.05))
    _lobby_actor = actor

var _lobby_actor: Node3D
var _lobby_arm_nodes: Array[Dictionary] = []
var _lobby_leg_nodes: Array[Dictionary] = []
var _lobby_anim := "idle"

func _play_wave() -> void:
    _lobby_anim = "wave"

func _play_dance() -> void:
    _lobby_anim = "dance"

func _reset_pose() -> void:
    _lobby_anim = "idle"
    for item in _lobby_arm_nodes:
        var arm_node: MeshInstance3D = item["node"]
        var side: float = item["side"]
        arm_node.rotation.z = side * -0.22
    for item in _lobby_leg_nodes:
        var leg_node: MeshInstance3D = item["node"]
        leg_node.rotation.z = 0.0

func _process(delta: float) -> void:
    if is_instance_valid(_lobby_actor):
        var t := Time.get_ticks_msec() * 0.001
        _lobby_actor.rotation.y = sin(t * 0.45) * 0.06
        _lobby_actor.position.y = 0.28 + sin(t * 1.7) * 0.012
        for item in _lobby_arm_nodes:
            var arm_node: MeshInstance3D = item["node"]
            var side: float = item["side"]
            if _lobby_anim == "wave" and side > 0.0:
                arm_node.rotation.z = 1.15 + sin(t * 7.0) * 0.30
            elif _lobby_anim == "dance":
                arm_node.rotation.z = side * (0.78 + sin(t * 5.2 + side) * 0.30)
            else:
                arm_node.rotation.z = side * -0.22
        for item in _lobby_leg_nodes:
            var leg_node: MeshInstance3D = item["node"]
            var side: float = item["side"]
            if _lobby_anim == "dance":
                leg_node.rotation.z = sin(t * 5.2 + side) * 0.22
            else:
                leg_node.rotation.z = 0.0

func _open_settings() -> void:
    _open_menu_page("الإعدادات")

func _open_inbox() -> void:
    _open_menu_page("البريد")

func _open_more() -> void:
    _open_menu_page("المزيد")

func _open_menu_page(page_name: String) -> void:
    current_page = "menu"
    _clear()
    _background()
    _panel(self, Vector2(340, 125), Vector2(600, 440), Color(0.025, 0.03, 0.035, 0.96), GOLD)
    _label(self, page_name, Vector2(370, 145), Vector2(540, 50), 28, GOLD, true)
    var detail := "هذه الصفحة جزء من واجهة اللوبي التجريبية." if not english else "This page belongs to the lobby interface prototype."
    _label(self, detail, Vector2(385, 240), Vector2(510, 90), 18, WHITE, true)
    _button(self, "رجوع إلى اللوبي" if not english else "BACK TO LOBBY", Vector2(485, 440), Vector2(310, 58), Callable(self, "_show_lobby"), true)

func _cycle_mode() -> void:
    _open_menu_page("اختيار النمط")

func _start_placeholder() -> void:
    _open_menu_page("اللوبي فقط - الدخول للمعركة لاحقاً")

func _create_account() -> void:
    if auth_busy:
        return
    var email := signup_email_input.text.strip_edges().to_lower()
    var password := signup_pass_input.text
    if not email.contains("@") or not email.contains(".") or password.length() < 6 or password != signup_confirm_input.text:
        _show_auth_message("تثبت من الإيميل وكلمة السر (6 أحرف على الأقل) وتأكيدها.", 610)
        return
    auth_busy = true
    _show_auth_message("جاري إنشاء الحساب...", 610)
    var result: Dictionary = await _auth_request(HTTPClient.METHOD_POST, "/auth/v1/signup", {"email": email, "password": password})
    auth_busy = false
    if not result.get("ok", false):
        _show_auth_message(str(result.get("error", "فشل إنشاء الحساب.")), 610)
        return
    _show_login()
    _show_auth_message("تفقد بريدك واضغط رابط التأكيد، ثم ارجع وسجّل الدخول.", 600)

func _login_account() -> void:
    if auth_busy:
        return
    var email := login_email_input.text.strip_edges().to_lower()
    var password := login_pass_input.text
    if not email.contains("@") or password.is_empty():
        _show_auth_message("اكتب البريد الإلكتروني وكلمة السر.", 600)
        return
    auth_busy = true
    _show_auth_message("جاري تسجيل الدخول...", 600)
    var result: Dictionary = await _auth_request(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password", {"email": email, "password": password})
    auth_busy = false
    if not result.get("ok", false):
        _show_auth_message(str(result.get("error", "تعذّر تسجيل الدخول. تأكد من تأكيد البريد.")), 600)
        return
    var data: Dictionary = result.get("data", {})
    var refresh_token := str(data.get("refresh_token", ""))
    if refresh_token == "":
        _show_auth_message("لم يتم تأكيد البريد بعد. افتح رسالة Supabase واضغط رابط التأكيد.", 600)
        return
    account_store.set_value("session", "refresh_token", refresh_token)
    account_store.set_value("session", "email", email)
    account_store.save(ACCOUNT_FILE)
    session_username = email.get_slice("@", 0)
    _show_lobby()

func _logout() -> void:
    account_store.set_value("session", "refresh_token", "")
    account_store.set_value("session", "email", "")
    account_store.save(ACCOUNT_FILE)
    session_username = ""
    _show_login_choices()
