extends Node


func change_scene_to(scene_path: String) -> void:
    if not ResourceLoader.exists(scene_path):
        push_error("Scene not found: " + scene_path)
        return

    var error: Error = get_tree().change_scene_to_file(scene_path)

    if error != OK:
        push_error("Failed to change scene: " + str(error))
