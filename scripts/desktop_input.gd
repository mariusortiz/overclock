class_name DesktopInput
## Mouse play on a computer (desktop and web), shared by every 3D mode: the
## first left click captures the mouse, later ones fire; the right button,
## held, aims. Clicks emulated from touch are ignored (phones use the touch
## controls). Escape is the pause menu's (it frees the mouse).


## Handles `event` if it is one of those clicks. Returns whether it was.
static func handle(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	var click := event as InputEventMouseButton
	if click.button_index == MOUSE_BUTTON_LEFT:
		if not click.pressed:
			Input.action_release("fire")
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			Input.action_press("fire")
		return true
	if click.button_index == MOUSE_BUTTON_RIGHT:
		if click.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.action_press("aim")
		else:
			Input.action_release("aim")
		return true
	return false
