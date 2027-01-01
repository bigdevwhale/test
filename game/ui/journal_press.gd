extends Button
## Leave hit testing and activation to Godot while the page draws the ink.
var artwork:Callable

func _init()->void:
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	focus_mode=Control.FOCUS_NONE
	flat=true
	for state in ["normal","pressed","hover","focus","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func _draw()->void:
	if not artwork.is_valid():return
	if is_pressed():draw_set_transform(Vector2(0.,2.))
	artwork.call(self,is_hovered())
