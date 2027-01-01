class_name Gamepad
## Геймпад. Слушаем все подключённые сразу: неважно, какой по счёту в руках.

const DEVICES := 8
const DEADZONE := 0.2  # стик в покое чуть дрожит, это не считаем
const TRIGGER := 0.3   # насколько надо нажать курок


static func pressed(button: JoyButton) -> bool:
	for device in DEVICES:
		if Input.is_joy_button_pressed(device, button):
			return true
	return false


static func trigger(axis: JoyAxis) -> bool:
	for device in DEVICES:
		if Input.get_joy_axis(device, axis) > TRIGGER:
			return true
	return false


## Куда и насколько сильно отклонён стик: длина от 0 до 1.
static func stick(axis_x: JoyAxis, axis_y: JoyAxis) -> Vector2:
	var strongest := Vector2.ZERO
	for device in DEVICES:
		var tilt := Vector2(Input.get_joy_axis(device, axis_x), Input.get_joy_axis(device, axis_y))
		if tilt.length() > strongest.length():
			strongest = tilt
	var power := clampf((strongest.length() - DEADZONE) / (1.0 - DEADZONE), 0.0, 1.0)
	return strongest.normalized() * power
