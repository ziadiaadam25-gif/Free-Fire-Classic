extends Node3D
## Loads the real, rigged Adam character when its licensed GLB asset is added.
## Expected asset: res://assets/characters/adam.glb

const MODEL_PATH := "res://assets/characters/adam.glb"
const IDLE_HINTS := ["idle", "stand", "breath"]

var model_instance: Node3D
var animation_player: AnimationPlayer
var load_status := "لم يتم العثور على ملف آدم 3D."
var model_loaded := false
var _touching := false

func load_character() -> bool:
    model_loaded = false
    if not ResourceLoader.exists(MODEL_PATH):
        load_status = "ملف آدم 3D غير موجود بعد: assets/characters/adam.glb"
        return false

    var packed := load(MODEL_PATH) as PackedScene
    if packed == null:
        load_status = "تعذّر فتح ملف آدم. يلزم ملف GLB صالح."
        return false

    model_instance = packed.instantiate() as Node3D
    if model_instance == null:
        load_status = "ملف آدم لا يحتوي على جذر 3D صالح."
        return false

    add_child(model_instance)
    _fit_model_to_preview()
    var skeleton := _find_skeleton(model_instance)
    if skeleton == null:
        model_instance.queue_free()
        model_instance = null
        load_status = "ملف آدم لا يحتوي على هيكل مفاصل Skeleton3D."
        return false

    _set_relaxed_standing_pose(skeleton)
    animation_player = _find_animation_player(model_instance)
    model_loaded = true
    if animation_player != null:
        _play_idle_animation()
        load_status = "تم تحميل آدم مع هيكل المفاصل."
    else:
        load_status = "تم تحميل آدم؛ نحتاج إضافة حركاته لاحقاً."
    return true

func _set_relaxed_standing_pose(skeleton: Skeleton3D) -> void:
    # Apply a subtle relaxed arm pose to common humanoid rig naming schemes.
    # Bone names vary by exporter, so only recognized arm bones are adjusted.
    for index in range(skeleton.get_bone_count()):
        var bone_name := skeleton.get_bone_name(index).to_lower().replace("-", "_").replace(" ", "_")
        if bone_name.contains("upperarm") or bone_name.contains("upper_arm") or bone_name.contains("arm_upper"):
            var side_angle := -0.16 if (bone_name.contains("l") or bone_name.contains("left")) else 0.16
            skeleton.set_bone_pose_rotation(index, Quaternion(Vector3.FORWARD, side_angle))
        elif bone_name.contains("lowerarm") or bone_name.contains("lower_arm") or bone_name.contains("forearm"):
            skeleton.set_bone_pose_rotation(index, Quaternion(Vector3.RIGHT, -0.12))

func _fit_model_to_preview() -> void:
    if model_instance == null:
        return
    var meshes: Array[MeshInstance3D] = []
    _collect_meshes(model_instance, meshes)
    var bounds := AABB()
    var has_bounds := false
    for mesh_node in meshes:
        var mesh_bounds := mesh_node.global_transform * mesh_node.get_aabb()
        if not has_bounds:
            bounds = mesh_bounds
            has_bounds = true
        else:
            bounds = bounds.merge(mesh_bounds)
    if not has_bounds:
        return
    var max_dimension := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
    if max_dimension <= 0.001:
        return
    model_instance.position -= bounds.get_center()
    model_instance.scale = Vector3.ONE * (2.15 / max_dimension)

func _collect_meshes(node: Node, output: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        output.append(node as MeshInstance3D)
    for child in node.get_children():
        _collect_meshes(child, output)

func _play_idle_animation() -> void:
    if animation_player == null:
        return
    for animation_name in animation_player.get_animation_list():
        var normalized := animation_name.to_lower()
        for hint in IDLE_HINTS:
            if normalized.contains(hint):
                animation_player.play(animation_name)
                return

func handle_preview_input(event: InputEvent) -> void:
    if not model_loaded:
        return
    if event is InputEventScreenDrag:
        rotate_y(-event.relative.x * 0.008)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        rotate_y(-event.relative.x * 0.008)

func _find_skeleton(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child in node.get_children():
        var found := _find_skeleton(child)
        if found != null:
            return found
    return null

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null
