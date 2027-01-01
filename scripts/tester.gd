class_name Tester
extends CanvasLayer
## Пауза и режим тестировщика: выключатели и ползунки, которые меняют игру на ходу.
## Обычные значения берёт из самой игры, поэтому здесь они не повторяются.

@export var bike: Bike
@export var race: Race
@export var ramps: Ramps

# Что можно менять. id — имя свойства, по нему же Claude переносит числа в игру.
# node — у кого это свойство. show — во сколько раз умножить число для показа.
const SWITCHES: Array[Dictionary] = [
	{id = "with_rivals", node = "race", name = "Соперники"},
	{id = "attacks", node = "race", name = "Соперники нападают"},
	{id = "invulnerable", node = "bike", name = "Я неуязвим"},
	{id = "endless", node = "gun", name = "Бесконечные патроны"},
	{id = "enabled", node = "ramps", name = "Трамплины"},
]
const SLIDERS: Array[Dictionary] = [
	{id = "acceleration", node = "bike", name = "Разгон", low = 2.0, high = 40.0, step = 1.0, unit = "м/с²"},
	{id = "max_speed", node = "bike", name = "Максимальная скорость", low = 10.0, high = 60.0, step = 1.0,
			unit = "км/ч", show = 3.6},
	{id = "braking", node = "bike", name = "Торможение", low = 5.0, high = 60.0, step = 1.0, unit = "м/с²"},
	{id = "turning", node = "bike", name = "Резкость руля", low = 0.3, high = 3.0, step = 0.1, unit = "×"},
	{id = "angle", node = "ramps", name = "Крутизна трамплина", low = 4.0, high = 30.0, step = 1.0, unit = "°"},
	{id = "gravity", node = "ramps", name = "Сила тяжести", low = 4.0, high = 40.0, step = 1.0, unit = "м/с²"},
	{id = "air_control", node = "ramps", name = "Руль в воздухе", low = 0.0, high = 1.0, step = 0.1, unit = "×"},
]
const CHANGED_COLOR := Color(1.0, 0.8, 0.3)

# Изменённое помним и после «Начать заново», но не после перезагрузки страницы.
static var _changed := {}

var _usual := {}    # обычные значения
var _controls := {} # выключатель или ползунок для каждого id
var _labels := {}   # подпись ползунка

@onready var _nodes := {bike = bike, race = race, gun = bike.gun, ramps = ramps}
@onready var _switches: VBoxContainer = %Switches
@onready var _sliders: GridContainer = %Sliders
@onready var _note: Label = %Note
@onready var _resume: Button = %Resume


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает, когда остальное стоит
	visible = false
	for setting in SWITCHES + SLIDERS:
		_usual[setting.id] = _nodes[setting.node].get(setting.id)
	SWITCHES.map(_add_switch)
	SLIDERS.map(_add_slider)
	_resume.pressed.connect(_set_paused.bind(false))
	%Restart.pressed.connect(_restart)
	%Reset.pressed.connect(_reset)
	%Copy.pressed.connect(_copy)
	# Соперники появляются чуть позже остальной сцены, ждём их.
	_apply_all.call_deferred()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE and key.pressed and not key.echo
			or button != null and button.button_index == JOY_BUTTON_START and button.pressed):
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	_note.text = ""
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # потом её снова спрячет прицел
		_resume.grab_focus()  # чтобы выбирать геймпадом или стрелками


func _add_switch(setting: Dictionary) -> void:
	var control := CheckButton.new()
	control.text = setting.name
	control.toggled.connect(_change.bind(setting))
	_switches.add_child(control)
	_controls[setting.id] = control


func _add_slider(setting: Dictionary) -> void:
	var label := Label.new()
	var control := HSlider.new()
	control.min_value = setting.low
	control.max_value = setting.high
	control.step = setting.step
	control.custom_minimum_size = Vector2(340.0, 26.0)
	control.value_changed.connect(_change.bind(setting))
	var cell := VBoxContainer.new()
	cell.add_child(label)
	cell.add_child(control)
	_sliders.add_child(cell)
	_controls[setting.id] = control
	_labels[setting.id] = label


func _change(value: Variant, setting: Dictionary) -> void:
	if _same(value, _usual[setting.id]):
		_changed.erase(setting.id)
	else:
		_changed[setting.id] = value
	_note.text = ""
	_apply(setting)


func _apply_all() -> void:
	(SWITCHES + SLIDERS).map(_apply)


## Передаёт значение игре и показывает его на панели.
func _apply(setting: Dictionary) -> void:
	var id: String = setting.id
	var value: Variant = _changed.get(id, _usual[id])
	_nodes[setting.node].set(id, value)
	var control: Control = _controls[id]
	if control is CheckButton:
		control.set_pressed_no_signal(value)
	else:
		control.set_value_no_signal(value)
		_labels[id].text = "%s: %s" % [setting.name, _shown(setting, value)]
	var tinted: Control = _labels.get(id, control)
	tinted.modulate = CHANGED_COLOR if id in _changed else Color.WHITE


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _reset() -> void:
	_changed.clear()
	_apply_all()
	_note.text = "Всё как было"


func _copy() -> void:
	var text := settings_text()
	_note.text = "Скопировано: вставь в чат"
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(text)
		return
	# Если браузер не разрешил копировать, он покажет окошко с этим же текстом.
	JavaScriptBridge.eval("""(async (text) => {
		try { await navigator.clipboard.writeText(text); }
		catch (e) { window.prompt('Скопируй этот текст', text); }
	})(%s)""" % JSON.stringify(text), true)


## Только то, что отличается от обычного.
func settings_text() -> String:
	var lines: PackedStringArray = ["Настройки мотоигры"]
	for setting in SLIDERS:
		if setting.id in _changed:
			lines.append("%s: %s, было %s (%s = %s)" % [setting.name, _shown(setting, _changed[setting.id]),
					_shown(setting, _usual[setting.id]), setting.id, snappedf(_changed[setting.id], 0.01)])
	for setting in SWITCHES:
		if setting.id in _changed:
			lines.append("%s: %s (для проверки)" % [setting.name, "да" if _changed[setting.id] else "нет"])
	if lines.size() == 1:
		lines.append("всё обычное")
	return "\n".join(lines)


func _shown(setting: Dictionary, value: float) -> String:
	var number := value * float(setting.get("show", 1.0))
	return ("%.1f %s" if setting.step < 1.0 else "%.0f %s") % [number, setting.unit]


func _same(a: Variant, b: Variant) -> bool:
	return a == b if a is bool else is_equal_approx(a, b)
