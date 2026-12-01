class_name VRKeyboard
extends PanelContainer

var target: LineEdit
var uppercase := false:
	set(value):
		uppercase = value
		_refresh_shift()
var editing_password := false
var editor: LineEdit
var heading: Label
var shift_button: Button
var reveal_button: Button

func _ready() -> void:
	theme = Widgets.theme()
	position = (get_viewport_rect().size - Vector2(830, 680)) / 2.0
	custom_minimum_size = Vector2(830, 680)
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
	var shortcuts := HBoxContainer.new()
	body.add_child(shortcuts)
	for prefix in ["http://", "https://"]:
		var key := Widgets.button(prefix, _insert.bind(prefix), shortcuts)
		key.focus_mode = Control.FOCUS_NONE
	for letters in ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm", ":/.-_@!?#", "$%&*+=()"]:
		var row := HBoxContainer.new()
		body.add_child(row)
		for letter in letters:
			var key := Widgets.button(letter, _type.bind(letter), row)
			key.custom_minimum_size = Vector2(64, 52)
			key.focus_mode = Control.FOCUS_NONE
	reveal_button = Widgets.attach_password_reveal(editor)
	reveal_button.pressed.connect(_toggle_reveal)
	reveal_button.hide()
	var actions := HBoxContainer.new()
	body.add_child(actions)
	shift_button = Widgets.button("Shift", func(): uppercase = not uppercase, actions)
	shift_button.focus_mode = Control.FOCUS_NONE
	Widgets.button("Space", _type.bind(" "), actions)
	Widgets.button("Backspace", _backspace, actions)
	Widgets.button("Done", hide, actions)
	_refresh_shift()

func edit(field: LineEdit) -> void:
	if not is_instance_valid(field): return
	target = field
	heading.text = field.placeholder_text
	editing_password = field.secret or field.get_node_or_null("Reveal") != null
	editor.secret = field.secret if editing_password else false
	editor.text = field.text
	editor.caret_column = editor.text.length()
	_refresh_reveal()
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

func _refresh_shift() -> void:
	if not is_instance_valid(shift_button): return
	if uppercase: Widgets.accent(shift_button)
	else: Widgets.clear_accent(shift_button)

func _refresh_reveal() -> void:
	if not is_instance_valid(reveal_button): return
	reveal_button.visible = editing_password
	Widgets.reserve_reveal_space(editor, editing_password)
	if editing_password: Widgets.style_password_reveal(reveal_button, editor.secret)

func _type(value: String) -> void:
	_insert(value.to_upper() if uppercase else value)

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

