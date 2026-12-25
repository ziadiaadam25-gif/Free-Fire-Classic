extends Control

var english := false
var page_panel: Panel
var message_label: Label

const GOLD := Color(0.94, 0.72, 0.30)
const CREAM := Color(0.96, 0.92, 0.82)
const MUTED := Color(0.72, 0.75, 0.77)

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

func _panel(parent: Node, pos: Vector2, box_size: Vector2, color: Color, border := Color(0.48, 0.36, 0.20)) -> Panel:
    var item := Panel.new()
    item.position = pos
    item.size = box_size
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(8)
    item.add_theme_stylebox_override("panel", style)
    parent.add_child(item)
    return item

func _button(parent: Node, value: String, pos: Vector2, box_size: Vector2, callback: Callable, primary := false) -> Button:
    var item := Button.new()
    item.text = value
    item.position = pos
    item.size = box_size
    item.add_theme_font_size_override("font_size", 20 if primary else 16)
    item.add_theme_color_override("font_color", Color(0.12, 0.11, 0.09) if primary else CREAM)
    var normal := StyleBoxFlat.new()
    normal.bg_color = GOLD if primary else Color(0.10, 0.13, 0.16, 0.96)
    normal.border_color = Color(1.0, 0.84, 0.48) if primary else Color(0.43, 0.48, 0.49)
    normal.set_border_width_all(2 if primary else 1)
    normal.set_corner_radius_all(7)
    item.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color(1.0, 0.81, 0.42) if primary else Color(0.17, 0.22, 0.25)
    item.add_theme_stylebox_override("hover", hover)
    item.pressed.connect(callback)
    parent.add_child(item)
    return item

func _build_lobby() -> void:
    for child in get_children():
        child.queue_free()

    var bg := ColorRect.new()
    bg.color = Color(0.055, 0.075, 0.095)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var horizon := ColorRect.new()
    horizon.position = Vector2(0, 300)
    horizon.size = Vector2(1280, 420)
    horizon.color = Color(0.12, 0.16, 0.17)
    add_child(horizon)

    var glow := ColorRect.new()
    glow.position = Vector2(420, 115)
    glow.size = Vector2(440, 470)
    glow.color = Color(0.20, 0.22, 0.19, 0.55)
    add_child(glow)

    _panel(self, Vector2(18, 16), Vector2(1244, 76), Color(0.035, 0.045, 0.055, 0.94), Color(0.48, 0.36, 0.20))
    _label(self, "FREE FIRE", Vector2(38, 22), Vector2(190, 34), 27, GOLD)
    _label(self, "CLASSIC  •  2018", Vector2(40, 52), Vector2(190, 24), 13, MUTED)
    _label(self, "PLAYER: ZINIX", Vector2(845, 22), Vector2(190, 28), 17, CREAM, true)
    _label(self, "المستوى  12", Vector2(850, 48), Vector2(180, 22), 13, MUTED, true)
    _panel(self, Vector2(1050, 28), Vector2(92, 42), Color(0.13, 0.15, 0.15))
    _label(self, "◈  1200", Vector2(1052, 30), Vector2(88, 38), 15, GOLD, true)
    _panel(self, Vector2(1150, 28), Vector2(96, 42), Color(0.13, 0.15, 0.15))
    _label(self, "◆  250", Vector2(1152, 30), Vector2(92, 38), 15, CREAM, true)

    # Original stylized avatar silhouette in the center of the lobby.
    var shadow := ColorRect.new()
    shadow.position = Vector2(540, 580)
    shadow.size = Vector2(210, 18)
    shadow.color = Color(0.025, 0.03, 0.03, 0.8)
    add_child(shadow)
    var legs := ColorRect.new()
    legs.position = Vector2(600, 420)
    legs.size = Vector2(92, 155)
    legs.color = Color(0.045, 0.055, 0.065)
    add_child(legs)
    var torso := ColorRect.new()
    torso.position = Vector2(565, 270)
    torso.size = Vector2(160, 190)
    torso.color = Color(0.16, 0.20, 0.22)
    add_child(torso)
    var head := Panel.new()
    head.position = Vector2(605, 188)
    head.size = Vector2(82, 88)
    var head_style := StyleBoxFlat.new()
    head_style.bg_color = Color(0.62, 0.48, 0.35)
    head_style.set_corner_radius_all(32)
    head.add_theme_stylebox_override("panel", head_style)
    add_child(head)
    var vest := ColorRect.new()
    vest.position = Vector2(585, 285)
    vest.size = Vector2(120, 135)
    vest.color = Color(0.37, 0.29, 0.18)
    add_child(vest)
    _label(self, "CLASSIC SURVIVOR", Vector2(500, 605), Vector2(290, 28), 15, GOLD, true)

    # Left-side classic menu.
    var menu := _panel(self, Vector2(24, 125), Vector2(220, 390), Color(0.035, 0.05, 0.06, 0.88))
    _label(menu, "القائمة الرئيسية" if not english else "MAIN MENU", Vector2(12, 8), Vector2(196, 34), 18, GOLD, true)
    _button(menu, "المتجر" if not english else "STORE", Vector2(14, 58), Vector2(192, 48), Callable(self, "_open_page").bind("store"))
    _button(menu, "الشخصية" if not english else "CHARACTER", Vector2(14, 114), Vector2(192, 48), Callable(self, "_open_page").bind("character"))
    _button(menu, "الخزنة" if not english else "VAULT", Vector2(14, 170), Vector2(192, 48), Callable(self, "_open_page").bind("vault"))
    _button(menu, "الأحداث" if not english else "EVENTS", Vector2(14, 226), Vector2(192, 48), Callable(self, "_open_page").bind("events"))
    _button(menu, "الإعدادات" if not english else "SETTINGS", Vector2(14, 282), Vector2(192, 48), Callable(self, "_open_page").bind("settings"))

    # Match panel and start action.
    _panel(self, Vector2(910, 405), Vector2(340, 180), Color(0.035, 0.05, 0.06, 0.94))
    _label(self, "اختيار النمط" if not english else "SELECT MODE", Vector2(930, 414), Vector2(300, 30), 19, GOLD, true)
    _label(self, "باتل رويال  •  كلاسيكي" if not english else "BATTLE ROYALE  •  CLASSIC", Vector2(930, 450), Vector2(300, 28), 16, CREAM, true)
    _button(self, "ابدأ اللعب" if not english else "START", Vector2(950, 493), Vector2(260, 62), Callable(self, "_start_match"), true)
    _label(self, "نسخة تجريبية من صنع المعجبين" if not english else "FAN-MADE CLASSIC PROJECT", Vector2(430, 680), Vector2(420, 22), 12, MUTED, true)

func _choose_language(use_english: bool) -> void:
    english = use_english
    _build_lobby()
    _open_page("settings")

func _open_page(section: String) -> void:
    if is_instance_valid(page_panel):
        page_panel.queue_free()
    page_panel = _panel(self, Vector2(365, 205), Vector2(550, 300), Color(0.035, 0.05, 0.06, 0.98), GOLD)
    var titles := {
        "store": "المتجر" if not english else "STORE",
        "character": "الشخصية" if not english else "CHARACTER",
        "vault": "الخزنة" if not english else "VAULT",
        "events": "الأحداث" if not english else "EVENTS",
        "settings": "الإعدادات" if not english else "SETTINGS"
    }
    var descriptions := {
        "store": "واجهة المتجر الكلاسيكية — العناصر التجريبية ستضاف لاحقاً." if not english else "Classic store screen — sample items will be added later.",
        "character": "ملف الشخصية والمظهر — هذه صفحة أولية قابلة للتطوير." if not english else "Character profile and appearance — starter page.",
        "vault": "الخزنة والملابس — صفحة أولية، دون عناصر شراء حقيقية." if not english else "Vault and outfits — starter page, no real purchases.",
        "events": "الأحداث والمهام الكلاسيكية." if not english else "Classic events and missions.",
        "settings": "الإعدادات الأساسية" if not english else "BASIC SETTINGS"
    }
    _label(page_panel, titles[section], Vector2(20, 24), Vector2(510, 42), 26, GOLD, true)
    _label(page_panel, descriptions[section], Vector2(32, 82), Vector2(486, 60), 18, CREAM, true)
    if section == "settings":
        _label(page_panel, "اللغة" if not english else "LANGUAGE", Vector2(42, 150), Vector2(150, 34), 17, GOLD)
        _button(page_panel, "العربية" if not english else "ARABIC", Vector2(205, 145), Vector2(135, 44), Callable(self, "_choose_language").bind(false))
        _button(page_panel, "English", Vector2(350, 145), Vector2(135, 44), Callable(self, "_choose_language").bind(true))
        _label(page_panel, "سيتم تطبيق التغيير بعد إعادة تشغيل اللعبة." if not english else "Restart the game to apply the language.", Vector2(42, 195), Vector2(466, 30), 13, MUTED, true)
    _button(page_panel, "رجوع" if not english else "BACK", Vector2(175, 245), Vector2(200, 42), Callable(self, "_close_page"))

func _close_page() -> void:
    if is_instance_valid(page_panel):
        page_panel.queue_free()
    page_panel = null

func _start_match() -> void:
    get_tree().change_scene_to_file("res://scenes/main.tscn")
