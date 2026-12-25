extends Control

var avatar_x := 610.0
var status_label: Label

func _ready() -> void:
    var bg := ColorRect.new()
    bg.color = Color(0.12, 0.17, 0.16)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var sky := ColorRect.new()
    sky.color = Color(0.12, 0.19, 0.23)
    sky.position = Vector2(0, 0)
    sky.size = Vector2(1280, 340)
    add_child(sky)
    var ground := ColorRect.new()
    ground.color = Color(0.22, 0.27, 0.18)
    ground.position = Vector2(0, 340)
    ground.size = Vector2(1280, 380)
    add_child(ground)
    _label("ساحة التدريب التجريبية", Vector2(390, 28), Vector2(500, 48), 28, Color(0.98, 0.83, 0.48), true)
    _label("هذه مساحة اختبار بسيطة — ليست مباراة أونلاين بعد.", Vector2(350, 78), Vector2(580, 30), 16, Color(0.94, 0.92, 0.85), true)
    _draw_avatar()
    _button("رجوع إلى اللوبي", Vector2(28, 28), Vector2(190, 52), _back)
    _button("تحرك يسار", Vector2(40, 580), Vector2(180, 72), _move_left)
    _button("تحرك يمين", Vector2(240, 580), Vector2(180, 72), _move_right)
    _button("إعادة الشخصية", Vector2(1020, 580), Vector2(220, 72), _reset)
    status_label = _label("استعمل أزرار الحركة للتجربة", Vector2(430, 650), Vector2(420, 30), 15, Color(1, 1, 1), true)

func _label(value: String, pos: Vector2, box_size: Vector2, font_size: int, color: Color, centered := false) -> Label:
    var item := Label.new()
    item.text = value
    item.position = pos
    item.size = box_size
    item.add_theme_font_size_override("font_size", font_size)
    item.add_theme_color_override("font_color", color)
    item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
    item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    add_child(item)
    return item

func _button(value: String, pos: Vector2, box_size: Vector2, callback: Callable) -> void:
    var item := Button.new()
    item.text = value
    item.position = pos
    item.size = box_size
    item.add_theme_font_size_override("font_size", 18)
    item.pressed.connect(callback)
    add_child(item)

func _draw_avatar() -> void:
    var shadow := ColorRect.new()
    shadow.name = "AvatarShadow"
    shadow.position = Vector2(avatar_x - 70, 520)
    shadow.size = Vector2(140, 16)
    shadow.color = Color(0.04, 0.05, 0.04, 0.7)
    add_child(shadow)
    var body := ColorRect.new()
    body.name = "AvatarBody"
    body.position = Vector2(avatar_x - 48, 370)
    body.size = Vector2(96, 150)
    body.color = Color(0.20, 0.25, 0.27)
    add_child(body)
    var head := ColorRect.new()
    head.name = "AvatarHead"
    head.position = Vector2(avatar_x - 30, 315)
    head.size = Vector2(60, 60)
    head.color = Color(0.63, 0.48, 0.35)
    add_child(head)

func _move_left() -> void:
    avatar_x = max(150.0, avatar_x - 65.0)
    _refresh_avatar()
    status_label.text = "تحركت الشخصية إلى اليسار"

func _move_right() -> void:
    avatar_x = min(1130.0, avatar_x + 65.0)
    _refresh_avatar()
    status_label.text = "تحركت الشخصية إلى اليمين"

func _reset() -> void:
    avatar_x = 610.0
    _refresh_avatar()
    status_label.text = "تمت إعادة الشخصية إلى الوسط"

func _refresh_avatar() -> void:
    for node_name in ["AvatarShadow", "AvatarBody", "AvatarHead"]:
        var node := get_node_or_null(node_name)
        if node:
            node.queue_free()
    _draw_avatar()

func _back() -> void:
    get_tree().change_scene_to_file("res://scenes/lobby.tscn")
