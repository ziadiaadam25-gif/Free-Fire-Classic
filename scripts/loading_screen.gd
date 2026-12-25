extends Control

@onready var loading_bar: ProgressBar = $Center/LoadingBar
@onready var status_label: Label = $Center/Status

func _ready() -> void:
    loading_bar.value = 0.0
    status_label.text = "LOADING..."
    var tween := create_tween()
    tween.tween_property(loading_bar, "value", 100.0, 2.8)
    await tween.finished
    status_label.text = "WELCOME BACK"
    await get_tree().create_timer(0.35).timeout
    get_tree().change_scene_to_file("res://scenes/main.tscn")
