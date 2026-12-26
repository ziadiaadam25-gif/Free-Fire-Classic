extends Control

# Keep the unfinished placeholder training scene from replacing the real lobby.
# Gameplay will be connected only after its real map and character controls are ready.
func _ready() -> void:
    get_tree().call_deferred("change_scene_to_file", "res://scenes/lobby.tscn")
