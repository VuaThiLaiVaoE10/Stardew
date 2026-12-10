extends SceneTree

func _initialize() -> void:
	call_deferred("_run_localization_checks")

func _run_localization_checks() -> void:
	var settings_path := "user://settings.cfg"
	var had_settings := FileAccess.file_exists(settings_path)
	var settings_backup := FileAccess.get_file_as_bytes(settings_path) if had_settings else PackedByteArray()
	var legacy_settings := ConfigFile.new()
	legacy_settings.set_value("localization", "locale", "zh_CN")
	var write_error := legacy_settings.save(settings_path)

	var locale_manager: Node = root.get_node("LocaleManager")
	locale_manager.call("_ready")
	var migrated_settings := ConfigFile.new()
	var migration_error := migrated_settings.load(settings_path)
	var migration_passed: bool = write_error == OK and migration_error == OK \
		and locale_manager.get("current_locale") == "vi" \
		and migrated_settings.get_value("localization", "locale", "") == "vi"

	var menu: Node = load("res://UI/game_start_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var selector: OptionButton = menu.get_node("Control/LanguageSelector")
	var menu_title: TextureRect = menu.get_node("Control/Title")
	var menu_create: TextureButton = menu.get_node("Control/Buttons/HBoxContainer/Create")
	var menu_load: TextureButton = menu.get_node("Control/Buttons/HBoxContainer/Load")
	var menu_coop: TextureButton = menu.get_node("Control/Buttons/HBoxContainer/Coop")
	var menu_exit: TextureButton = menu.get_node("Control/Buttons/HBoxContainer/Exit")
	var menu_passed: bool = selector.item_count == 2 \
		and selector.get_item_text(0) == "Tiếng Việt" \
		and selector.get_item_text(1) == "Tiếng Anh" \
		and menu_title is TextureRect \
		and menu_title.texture.resource_path == "res://Art/StardewValley/loose_sprite/logo.png" \
		and menu_create is TextureButton \
		and menu_load is TextureButton \
		and menu_coop is TextureButton \
		and menu_exit is TextureButton \
		and menu_create.texture_normal is AtlasTexture \
		and menu_create.texture_normal.region.size == Vector2(74, 57) \
		and menu_load.texture_normal is AtlasTexture \
		and menu_coop.texture_normal is AtlasTexture \
		and menu_exit.texture_normal is AtlasTexture
	var create_normal: AtlasTexture = menu_create.texture_normal
	var create_pressed: AtlasTexture = menu_create.texture_pressed
	var create_hover: AtlasTexture = menu_create.texture_hover
	menu_passed = menu_passed \
		and create_normal.atlas.resource_path == "res://Art/mini_games/menu_art_vi.png" \
		and create_normal.region == Rect2(0, 1, 74, 57) \
		and create_pressed.region == Rect2(0, 0, 74, 58) \
		and create_hover.region == Rect2(0, 58, 74, 58)
	menu.call("_on_language_selected", 1)
	var english_option_passed: bool = selector.selected == 1 \
		and menu_create.texture_normal.atlas.resource_path == "res://Art/mini_games/menu_art_en.png"
	menu.call("_on_language_selected", 0)

	var main_scene: Node = load("res://Main/MainScene.tscn").instantiate()
	root.add_child(main_scene)
	await process_frame
	var ui_manager := main_scene.get_node("MainCanvasLayer/UIManager")
	var hud_passed: bool = main_scene.get_node("MainCanvasLayer/Save").text == "Lưu" \
		and main_scene.get_node("MainCanvasLayer/Load").text == "Tải" \
		and main_scene.get_node("MainCanvasLayer/Seven").text == "Sang ngày tiếp theo" \
		and main_scene.get_node("MainCanvasLayer/Night").text == "Ban đêm" \
		and main_scene.get_node("MainCanvasLayer/Noon").text == "Ban ngày" \
		and main_scene.get_node("MainCanvasLayer/UIManager/TimeSystemUi/Day").text == "Ngày 1" \
		and main_scene.get_node("MainCanvasLayer/UIManager/TimeSystemUi/Week").text == "Thứ Hai" \
		and ui_manager.tr("石头") == "Đá" \
		and ui_manager.tr("打开背包") == "Mở túi đồ" \
		and ui_manager.tr("大家好！") == "Xin chào mọi người!"

	if had_settings:
		var backup_file := FileAccess.open(settings_path, FileAccess.WRITE)
		backup_file.store_buffer(settings_backup)
		backup_file.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))

	assert(migration_passed, "Existing Simplified Chinese settings should migrate to Vietnamese.")
	assert(menu_passed, "The startup menu should default to Vietnamese and retain English.")
	assert(english_option_passed, "The English menu option should remain selectable.")
	assert(hud_passed, "Gameplay HUD, item, inventory, and dialogue strings should display Vietnamese.")
	print("Vietnamese default, legacy setting migration, English option, and gameplay localization passed")
	quit()
