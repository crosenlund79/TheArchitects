extends SceneTree
## Dev tool (M003): rebuilds the shared UI Theme resource from
## UiStyle.build_theme() and saves it to res://assets/ui/architects_theme.tres.
##   godot --headless --path . --script tools/branding/make_theme.gd


func _initialize() -> void:
	var t := UiStyle.build_theme()
	var err := ResourceSaver.save(t, UiStyle.THEME_PATH)
	print("saved theme: ", error_string(err))
	quit(0 if err == OK else 1)
