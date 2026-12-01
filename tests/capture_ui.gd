extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var app: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await create_timer(1).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dist/login-preview.png")
	var password: LineEdit = app.page.get_child(3)
	password.grab_focus()
	await create_timer(0.3).timeout
	app.keyboard._type("x")
	assert(password.text == "x", "Keyboard edits must reach the selected field")
	assert(password.secret and app.keyboard.editor.secret and app.keyboard.reveal_button.visible, "Password entry starts hidden")
	var shortcuts: HBoxContainer = app.keyboard.shortcuts
	assert(not shortcuts.visible, "Scheme shortcuts stay hidden outside the server field")
	app.keyboard.shift_button.pressed.emit()
	var shift_style := app.keyboard.shift_button.get_theme_stylebox("normal") as StyleBoxFlat
	assert(shift_style != null and shift_style.border_color.is_equal_approx(Color("6de3cf")) and not shift_style.bg_color.is_equal_approx(Color("6de3cf")), "One Shift press outlines the key")
	assert(app.keyboard.letter_keys[0].text == "Q" and app.keyboard.letter_keys[-1].text == "M", "Letter keys show uppercase for one letter")
	app.keyboard._type("a")
	assert(password.text == "xA" and not app.keyboard.uppercase and app.keyboard.letter_keys[0].text == "q", "One Shift press applies to the next letter only")
	app.keyboard.shift_button.pressed.emit()
	app.keyboard.shift_button.pressed.emit()
	shift_style = app.keyboard.shift_button.get_theme_stylebox("normal") as StyleBoxFlat
	assert(shift_style != null and shift_style.bg_color.is_equal_approx(Color("6de3cf")), "A second Shift press fills the key for caps lock")
	app.keyboard._type("b")
	assert(password.text == "xAB" and app.keyboard.uppercase, "Caps lock stays on after a letter")
	app.keyboard.hide()
	assert(not app.keyboard.uppercase and app.keyboard.letter_keys[0].text == "q", "Closing the keyboard clears Shift")
	password.grab_focus()
	await process_frame
	app.keyboard._toggle_reveal()
	assert(not password.secret and not app.keyboard.editor.secret and password.text == "xAB", "Reveal shows the password in both fields")
	var form_reveal: Button = password.get_node("Reveal")
	form_reveal.pressed.emit()
	assert(password.secret and app.keyboard.editor.secret, "The password field eye hides the password again")
	app.keyboard._backspace()
	app.keyboard._backspace()
	app.keyboard._backspace()
	assert(password.text.is_empty(), "Backspace must remove the typed character")
	var address: LineEdit = app.page.get_child(1)
	address.text = ""
	app.keyboard.edit(address)
	await process_frame
	app.keyboard.uppercase = true
	assert(shortcuts.visible, "Scheme shortcuts appear for the server address")
	shortcuts.get_child(0).pressed.emit()
	assert(address.text == "http://", "The HTTP shortcut stays lowercase with Shift active")
	app.keyboard.editor.select_all()
	app.keyboard._backspace()
	shortcuts.get_child(1).pressed.emit()
	assert(address.text == "https://", "The HTTPS shortcut inserts the complete prefix")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dist/keyboard-preview.png")
	quit()
