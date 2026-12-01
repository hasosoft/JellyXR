class_name VRKeyboard
extends PanelContainer

enum Shift { OFF, ONCE, LOCK }

var target: LineEdit
var shift := Shift.OFF
var uppercase: bool:
	get:
		return shift != Shift.OFF
	set(value):
		shift = Shift.LOCK if value else Shift.OFF
		_refresh_shift()
var editing_password := false
var editor: LineEdit
var heading: Label
const BACKSPACE_DELAY := 0.5
const BACKSPACE_REPEAT := 0.05

var shift_button: Button
var reveal_button: Button
var backspace_button: Button
var shortcuts: HBoxContainer
var letter_keys: Array[Button] = []
var backspace_held := false
var backspace_wait := 0.0

func _ready() -> void:
	theme = Widgets.theme()
	custom_minimum_size = Vector2(830, 0)
	var background := StyleBoxFlat.new()
	background.bg_color = Color("142632")
	background.set_border_width_all(3)
	background.border_color = Color("6de3cf")
	background.set_content_margin_all(22)
	add_theme_stylebox_override("panel", background)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	add_child(body)
	heading = Widgets.label("Type", body)
	editor = Widgets.input("", body)
	editor.virtual_keyboard_enabled = false
	editor.text_changed.connect(func(value: String):
		if is_instance_valid(target): target.text = value)
	shortcuts = HBoxContainer.new()
	body.add_child(shortcuts)
	shortcuts.hide()
	for prefix in ["http://", "https://"]:
		var key := Widgets.button(prefix, _insert.bind(prefix), shortcuts)
		key.focus_mode = Control.FOCUS_NONE
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for letters in ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm", ":/.-_@!?#", "$%&*+=()"]:
		var row := HBoxContainer.new()
		body.add_child(row)
		for letter in letters:
			var key := Widgets.button(letter, _type.bind(letter), row)
			key.custom_minimum_size = Vector2(64, 52)
			key.focus_mode = Control.FOCUS_NONE
			if letter >= "a" and letter <= "z": letter_keys.append(key)
	reveal_button = Widgets.attach_password_reveal(editor)
	reveal_button.pressed.connect(_toggle_reveal)
	reveal_button.hide()
	var actions := HBoxContainer.new()
	body.add_child(actions)
	shift_button = Widgets.button("Shift", _press_shift, actions)
	shift_button.focus_mode = Control.FOCUS_NONE
	Widgets.button("Space", _type.bind(" "), actions)
	backspace_button = Widgets.button("Backspace", func(): pass, actions)
	backspace_button.focus_mode = Control.FOCUS_NONE
	backspace_button.button_down.connect(_backspace_down)
	backspace_button.button_up.connect(_backspace_up)
	Widgets.button("Done", hide, actions)
	_refresh_shift()
	_fit_keyboard()
	set_process(false)

func edit(field: LineEdit) -> void:
	if not is_instance_valid(field): return
	target = field
	heading.text = field.placeholder_text
	editing_password = field.secret or field.get_node_or_null("Reveal") != null
	editor.secret = field.secret if editing_password else false
	editor.text = field.text
	editor.caret_column = editor.text.length()
	_refresh_reveal()
	_refresh_shortcuts()
	show()
	editor.grab_focus.call_deferred()

func sync_secret(field: LineEdit) -> void:
	if target != field: return
	editor.secret = field.secret
	_refresh_reveal()

func _toggle_reveal() -> void:
	if not editing_password or not is_instance_valid(target): return
	target.secret = not target.secret
	editor.secret = target.secret
	var form_reveal := target.get_node_or_null("Reveal") as Button
	if form_reveal: Widgets.style_password_reveal(form_reveal, target.secret)
	_refresh_reveal()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_stop_backspace()
		if shift != Shift.OFF:
			shift = Shift.OFF
			_refresh_shift()

func _input(event: InputEvent) -> void:
	if backspace_held and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_stop_backspace()

func _process(delta: float) -> void:
	if not backspace_held or not visible:
		_stop_backspace()
		return
	backspace_wait -= delta
	if backspace_wait > 0.0:
		return
	_backspace()
	backspace_wait = BACKSPACE_REPEAT

func _backspace_down() -> void:
	backspace_held = true
	backspace_wait = BACKSPACE_DELAY
	_backspace()
	set_process(true)

func _backspace_up() -> void:
	_stop_backspace()

func _stop_backspace() -> void:
	backspace_held = false
	set_process(false)

func _press_shift() -> void:
	match shift:
		Shift.OFF: shift = Shift.ONCE
		Shift.ONCE: shift = Shift.LOCK
		Shift.LOCK: shift = Shift.OFF
	_refresh_shift()

func _refresh_shift() -> void:
	for key in letter_keys:
		key.text = key.text.to_upper() if uppercase else key.text.to_lower()
	if not is_instance_valid(shift_button): return
	match shift:
		Shift.ONCE: Widgets.outline(shift_button)
		Shift.LOCK: Widgets.accent(shift_button)
		_: Widgets.clear_accent(shift_button)

func _refresh_shortcuts() -> void:
	shortcuts.visible = is_instance_valid(target) and bool(target.get_meta("url", false))
	_fit_keyboard()

func _fit_keyboard() -> void:
	update_minimum_size()
	reset_size()
	position = (get_viewport_rect().size - size) / 2.0

func _refresh_reveal() -> void:
	if not is_instance_valid(reveal_button): return
	reveal_button.visible = editing_password
	Widgets.reserve_reveal_space(editor, editing_password)
	if editing_password: Widgets.style_password_reveal(reveal_button, editor.secret)

func _type(value: String) -> void:
	_insert(value.to_upper() if uppercase else value)
	if shift == Shift.ONCE and value.length() == 1 and value >= "a" and value <= "z":
		shift = Shift.OFF
		_refresh_shift()

func _insert(value: String) -> void:
	if is_instance_valid(target):
		editor.insert_text_at_caret(value)
		target.text = editor.text

func _backspace() -> void:
	if not is_instance_valid(target): return
	if editor.has_selection():
		editor.delete_text(editor.get_selection_from_column(), editor.get_selection_to_column())
	elif editor.caret_column > 0:
		editor.delete_char_at_caret()
	target.text = editor.text

