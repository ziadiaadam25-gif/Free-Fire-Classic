extends Control

# Original fan-made lobby inspired by the classic Free Fire layout shown in the user's recordings.
# It is not an official Garena client and does not include Garena's proprietary 3D assets.
var english := false
var page_panel: Panel
const GOLD := Color(1.0, 0.68, 0.16)
const WHITE := Color(0.95, 0.95, 0.92)
const MUTED := Color(0.70, 0.73, 0.75)

func _ready() -> void:
    _build_lobby()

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
    item.add_theme_font_size_override("font_size", 19 if primary else 15)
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

func _build_lobby() -> void:
    for child in get_children():
        child.queue_free()
    page_panel = null

    var bg := ColorRect.new()
    bg.color = Color(0.045, 0.055, 0.065)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    # Smoky sunset / battlefield backdrop, made from layered original shapes.
    var sky := ColorRect.new()
    sky.position = Vector2(0, 0)
    sky.size = Vector2(1280, 430)
    sky.color = Color(0.16, 0.12, 0.10)
    add_child(sky)
    var distant := ColorRect.new()
    distant.position = Vector2(0, 360)
    distant.size = Vector2(1280, 170)
    distant.color = Color(0.12, 0.12, 0.11)
    add_child(distant)
    var floor := ColorRect.new()
    floor.position = Vector2(0, 520)
    floor.size = Vector2(1280, 200)
    floor.color = Color(0.075, 0.085, 0.08)
    add_child(floor)
    var light := ColorRect.new()
    light.position = Vector2(470, 120)
    light.size = Vector2(330, 420)
    light.color = Color(0.38, 0.20, 0.09, 0.22)
    add_child(light)

    # Top account strip and currency, similar placement to the reference recording.
    _panel(self, Vector2(16, 12), Vector2(1248, 64), Color(0.025, 0.03, 0.035, 0.90))
    _label(self, "FREE FIRE" if english else "فري فاير", Vector2(28, 17), Vector2(170, 32), 24, GOLD)
    _label(self, "CLASSIC • FAN PROJECT", Vector2(30, 43), Vector2(190, 20), 11, MUTED)
    _label(self, "PLAYER: ZINIX", Vector2(800, 18), Vector2(170, 28), 16, WHITE, true)
    _label(self, "LV. 12", Vector2(810, 42), Vector2(150, 20), 12, MUTED, true)
    _panel(self, Vector2(1000, 22), Vector2(105, 38), Color(0.12, 0.12, 0.12))
    _label(self, "◈ 3790", Vector2(1002, 23), Vector2(101, 36), 15, GOLD, true)
    _panel(self, Vector2(1115, 22), Vector2(115, 38), Color(0.12, 0.12, 0.12))
    _label(self, "◆ 250", Vector2(1117, 23), Vector2(111, 36), 15, WHITE, true)

    # Center character silhouette is a temporary original placeholder, not a game asset.
    var shadow := ColorRect.new()
    shadow.position = Vector2(510, 570)
    shadow.size = Vector2(250, 22)
    shadow.color = Color(0.02, 0.02, 0.02, 0.72)
    add_child(shadow)
    var legs := ColorRect.new()
    legs.position = Vector2(585, 405)
    legs.size = Vector2(105, 165)
    legs.color = Color(0.035, 0.045, 0.055)
    add_child(legs)
    var torso := ColorRect.new()
    torso.position = Vector2(550, 255)
    torso.size = Vector2(175, 185)
    torso.color = Color(0.15, 0.18, 0.20)
    add_child(torso)
    var jacket := ColorRect.new()
    jacket.position = Vector2(570, 272)
    jacket.size = Vector2(135, 145)
    jacket.color = Color(0.35, 0.21, 0.11)
    add_child(jacket)
    var head := Panel.new()
    head.position = Vector2(598, 175)
    head.size = Vector2(80, 88)
    var hs := StyleBoxFlat.new()
    hs.bg_color = Color(0.60, 0.45, 0.32)
    hs.set_corner_radius_all(28)
    head.add_theme_stylebox_override("panel", hs)
    add_child(head)
    _label(self, "ZINIX • SURVIVOR", Vector2(500, 590), Vector2(300, 26), 14, GOLD, true)

    # Side menu follows the familiar lobby menu stack.
    var menu := _panel(self, Vector2(22, 105), Vector2(205, 425), Color(0.025, 0.03, 0.035, 0.88))
    _label(menu, "القائمة" if not english else "MENU", Vector2(10, 8), Vector2(185, 30), 17, GOLD, true)
    _button(menu, "المتجر" if not english else "STORE", Vector2(12, 48), Vector2(181, 46), Callable(self, "_open_page").bind("store"))
    _button(menu, "المظهر" if not english else "APPEARANCE", Vector2(12, 100), Vector2(181, 46), Callable(self, "_open_page").bind("character"))
    _button(menu, "الخزنة" if not english else "VAULT", Vector2(12, 152), Vector2(181, 46), Callable(self, "_open_page").bind("vault"))
    _button(menu, "الحيوانات" if not english else "PET", Vector2(12, 204), Vector2(181, 46), Callable(self, "_open_page").bind("pet"))
    _button(menu, "الأحداث" if not english else "EVENTS", Vector2(12, 256), Vector2(181, 46), Callable(self, "_open_page").bind("events"))
    _button(menu, "الإعدادات ⚙" if not english else "SETTINGS ⚙", Vector2(12, 308), Vector2(181, 46), Callable(self, "_open_page").bind("settings"))

    # Event cards on the right and orange mode/start area at the bottom-right.
    _panel(self, Vector2(925, 115), Vector2(320, 130), Color(0.07, 0.055, 0.045, 0.92), GOLD)
    _label(self, "حدث كلاسيكي" if not english else "CLASSIC EVENT", Vector2(945, 128), Vector2(280, 28), 18, GOLD, true)
    _label(self, "عودة إلى الأيام القديمة" if not english else "BACK TO THE OLD DAYS", Vector2(945, 163), Vector2(280, 30), 15, WHITE, true)
    _button(self, "عرض الأحداث" if not english else "VIEW EVENTS", Vector2(990, 198), Vector2(190, 36), Callable(self, "_open_page").bind("events"))
    _panel(self, Vector2(925, 425), Vector2(320, 160), Color(0.025, 0.03, 0.035, 0.94))
    _label(self, "اختيار النمط" if not english else "MODE", Vector2(945, 435), Vector2(280, 28), 17, GOLD, true)
    _label(self, "باتل رويال • كلاسيكي" if not english else "BATTLE ROYALE • CLASSIC", Vector2(945, 468), Vector2(280, 28), 14, WHITE, true)
    _button(self, "ابدأ اللعب  ▶" if not english else "START  ▶", Vector2(950, 505), Vector2(270, 66), Callable(self, "_start_match"), true)
    _label(self, "مشروع مستقل مستوحى من الواجهة الكلاسيكية" if not english else "INDEPENDENT CLASSIC-INSPIRED PROJECT", Vector2(390, 680), Vector2(500, 20), 11, MUTED, true)

func _open_page(section: String) -> void:
    if is_instance_valid(page_panel):
        page_panel.queue_free()
    page_panel = _panel(self, Vector2(360, 205), Vector2(560, 300), Color(0.025, 0.03, 0.035, 0.98), GOLD)
    var titles := {
        "store": "المتجر" if not english else "STORE",
        "character": "المظهر والشخصية" if not english else "CHARACTER & LOOK",
        "vault": "الخزنة" if not english else "VAULT",
        "pet": "الحيوانات" if not english else "PET",
        "events": "الأحداث" if not english else "EVENTS",
        "settings": "الإعدادات الأساسية" if not english else "BASIC SETTINGS"
    }
    var descriptions := {
        "store": "صفحة متجر تجريبية؛ العناصر والأسعار الحقيقية غير مضافة." if not english else "Store preview. Real items and prices are not implemented.",
        "character": "تخصيص الشخصية سيضاف في تحديث لاحق." if not english else "Character customization will be added in a later update.",
        "vault": "الخزنة التجريبية — لا توجد مشتريات حقيقية." if not english else "Vault preview — no real purchases.",
        "pet": "صفحة الحيوانات الأليفة التجريبية." if not english else "Pet page preview.",
        "events": "الأحداث والمهام — واجهة أولية." if not english else "Events and missions — starter interface.",
        "settings": "اختيار اللغة" if not english else "Choose interface language"
    }
    _label(page_panel, titles[section], Vector2(20, 20), Vector2(520, 40), 24, GOLD, true)
    _label(page_panel, descriptions[section], Vector2(32, 78), Vector2(496, 55), 16, WHITE, true)
    if section == "settings":
        _label(page_panel, "اللغة" if not english else "LANGUAGE", Vector2(50, 145), Vector2(130, 32), 16, GOLD)
        _button(page_panel, "العربية", Vector2(205, 140), Vector2(130, 42), Callable(self, "_choose_language").bind(false))
        _button(page_panel, "English", Vector2(350, 140), Vector2(130, 42), Callable(self, "_choose_language").bind(true))
        _label(page_panel, "اللغة داخل الإعدادات، مثل القائمة العادية." if not english else "Language is selected here in Settings.", Vector2(35, 190), Vector2(490, 28), 12, MUTED, true)
    _button(page_panel, "رجوع" if not english else "BACK", Vector2(180, 245), Vector2(200, 42), Callable(self, "_close_page"))

func _choose_language(use_english: bool) -> void:
    english = use_english
    _build_lobby()
    _open_page("settings")

func _close_page() -> void:
    if is_instance_valid(page_panel):
        page_panel.queue_free()
    page_panel = null

func _start_match() -> void:
    get_tree().change_scene_to_file("res://scenes/main.tscn")
