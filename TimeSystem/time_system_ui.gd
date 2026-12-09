extends Control

@onready var hour_label: Label = %Hours
@onready var day_label: Label = %Day
@onready var week_label: Label = %Week
@onready var pointer: Sprite2D = $Pointer

var last_day := 0
var last_hour := 0
var last_minute := 0
var last_week := ""
var has_time := false

func _ready() -> void:
	TimeSystem.time_tick.connect(on_time_tick)
	LocaleManager.locale_changed.connect(_refresh_time_text)
	pointer.rotation = deg_to_rad(-180)
	last_day = TimeSystem.initial_day
	last_hour = TimeSystem.initial_hour
	last_minute = TimeSystem.initial_minute
	last_week = TimeSystem.weeks[0]
	has_time = true
	_refresh_time_text(LocaleManager.current_locale)

func on_time_tick(day:int,hour:int,minute:int,week) -> void:
	last_day = day
	last_hour = hour
	last_minute = minute
	last_week = str(week)
	has_time = true
	_refresh_time_text(LocaleManager.current_locale)
	var tween = create_tween()
	tween.tween_property(pointer,"rotation",deg_to_rad(180/24*hour-180),4)

func _refresh_time_text(_locale: String) -> void:
	if not has_time:
		return
	hour_label.text = "%02d:%02d" % [last_hour,last_minute]
	day_label.text = tr("DAY_FORMAT") % last_day
	week_label.text = tr(last_week)

	
