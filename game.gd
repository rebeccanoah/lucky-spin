extends Control

signal dialogue_choice(index: int)

const QUEUE = [["狗","熊","食蚁兽"],["雪豹","貘","蝙蝠"],["狐狸","食蚁兽","乌龟"]]
const NAMES = {"狗":"Dog","熊":"Bear","食蚁兽":"Anteater","雪豹":"Snow Leopard","貘":"Tapir","蝙蝠":"Bat","狐狸":"Fox","乌龟":"Turtle","主持人":"Host","旁白":"Narrator","EFY":"Efy"}
const ZH = ["谢谢参与","罐头食品","饮用水","小额现金","基础药品包","电池组","OEL 印花","现金大奖"]
const EN = ["No Prize","Canned Food","Drinking Water","Small Cash","Basic Med Kit","Battery Pack","OEL Stamp","Cash Jackpot"]
const COST = [0,3,3,8,15,25,0,1000]
const COLORS = ["FD615B","FF963F","FFE04D","A7DF49","46E6AE","41CEF9","A78AFF","FF79BF"]
const CENTER = Vector2(918,548)
const RADIUS = 365.0
const CUSTOMER_AREA = Rect2(92,440,322,595)
const SMALL_DIALOGUE_INK = Color("#38271B")
const STEP = TAU / 8
const WHEEL_RECT = Rect2(0,0,1920,1080)

var data: Dictionary
var lang := 0
var screen := ""
var scene_ui: Control
var modal: Control
var portrait: TextureRect
var dialogue_portrait: TextureRect
var dialogue_text_tween: Tween
var bubble: Label
var bubble_panel: Panel
var ledger: Label
var selection: Label
var status: Label
var action: Button
var previous: Button
var next: Button
var day := 1
var visitor := 0
var round_number := 0
var spins := 0
var income := 0
var spend := 0
var prior_met := false
var jackpot_seen := false
var stamp_given := false
var selected := 0
var rotation_angle := 0.0
var phase := ""
var remaining := 0.0
var drop_y := 0.0
var font := SystemFont.new()
var tv_font := SystemFont.new()
var soundtrack: AudioStreamPlayer
var tv_music: AudioStreamPlayer
var effect: AudioStreamPlayer

func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://game-data.json"))
	font.font_names = PackedStringArray(["Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Segoe UI"])
	tv_font.font_names = PackedStringArray(["Noto Serif CJK SC", "SimSun", "Songti SC", "Georgia"]) if OS.get_name() != "Windows" else PackedStringArray(["SimSun", "Georgia"])
	var ui_theme := Theme.new()
	ui_theme.default_font = font
	theme = ui_theme
	soundtrack = AudioStreamPlayer.new()
	effect = AudioStreamPlayer.new()
	tv_music = AudioStreamPlayer.new()
	add_child(soundtrack)
	add_child(tv_music)
	add_child(effect)
	_set_music(soundtrack, "res://Oel-Rainy-Corner-Electronic.wav", -21.0)
	_set_music(tv_music, "res://Oel-Late-Night-Slow.wav", -17.0)
	soundtrack.play()
	_title()

func tr2(zh: String, en: String) -> String:
	return en if lang == 1 else zh

func _box(parent: Control, area: Rect2, color: Color) -> ColorRect:
	var node := ColorRect.new()
	node.color = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = area.position
	node.size = area.size
	return node

func _dialogue_panel(parent: Control, area: Rect2, small: bool, tv: bool = false) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#F8E9CBE8") if small else (Color("#2E3732EB") if tv else Color("#102329A6"))
	style.set_corner_radius_all(20)
	style.anti_aliasing = true
	if small:
		style.border_color = Color("#654733")
		style.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel",style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	panel.position = area.position
	panel.size = area.size
	return panel

func _label(parent: Control, area: Rect2, content: String, point_size: int) -> Label:
	var node := Label.new()
	parent.add_child(node)
	node.position = area.position
	node.size = area.size
	node.text = content
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size", point_size)
	return node

func _button(parent: Control, area: Rect2, caption: String, handler: Callable) -> Button:
	var node := Button.new()
	parent.add_child(node)
	node.position = area.position
	node.size = area.size
	node.text = caption
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size", 32)
	node.pressed.connect(handler)
	return node

func _picture(parent: Control, area: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = area.position
	node.size = area.size
	return node

func _background(key: String) -> Texture2D:
	for ext in PackedStringArray([".png", ".jpg", ".webp"]):
		var path := "res://backgrounds/" + key + ext
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null

func _reset_screen(name: String) -> void:
	if is_instance_valid(scene_ui):
		remove_child(scene_ui)
		scene_ui.queue_free()
	screen = name
	scene_ui = Control.new()
	scene_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scene_ui)
	var art := _picture(scene_ui, WHEEL_RECT)
	art.z_index = -1
	art.texture = _background("street-day%d" % day) if name == "street" else _background(name)
	if name == "street":
		art.position = Vector2(-18,-12)
		art.size = Vector2(1956,1104)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if art.texture == null:
			art.texture = _background("street")
	queue_redraw()

func _title() -> void:
	day = 1
	_reset_screen("title")
	_label(scene_ui,Rect2(140,225,1570,170),tr2("幸运转盘","Lucky Spin"),110)
	_label(scene_ui,Rect2(146,400,1200,75),tr2("OEL 民生项目","OEL CIVIL WELFARE DIVISION"),32)
	_button(scene_ui,Rect2(150,570,470,85),tr2("开始游戏","Start Game"),_start)
	_button(scene_ui,Rect2(150,682,470,78),tr2("中文  /  English","English  /  中文"),func():
		lang = 1 - lang
		_title()
	)

func _start() -> void:
	jackpot_seen = false
	prior_met = false
	_reset_screen("street")
	await _sequence(["旁白游戏开场","旁白导入"])
	await get_tree().create_timer(0.45).timeout
	var shake := create_tween()
	for offset in [Vector2(-14,6), Vector2(11,-5), Vector2.ZERO, Vector2(-8,3), Vector2(6,-3), Vector2.ZERO]:
		shake.tween_property(scene_ui, "position", offset, 0.055)
	await shake.finished
	await _sequence(["初遇Efy1","初遇Efy2","初遇Efy3","初遇Efy4","初遇Efy5","初遇Efy6"])
	await _shift()

func _sequence(keys: Array) -> void:
	for key in keys:
		await _talk(key)

func _talk(key: String, street_anchor := Vector2.ZERO) -> void:
	var block: Dictionary = data["blocks"].get(key,{})
	if block.is_empty():
		push_error("Missing dialogue: " + key)
		return
	var kind: String = block["type"]
	var who: String = block["who"]
	var tv := kind == "深夜电视"
	var street := kind == "街角"
	var efy := who in ["EFY","？？？"]
	modal = Control.new()
	add_child(modal)
	modal.size = Vector2(1920,1080)
	var has_speaker := who != "旁白"
	var back := _picture(modal,WHEEL_RECT)
	if tv:
		back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		back.texture = _background("late-night")
		_box(modal,WHEEL_RECT,Color("#ECFFE423"))
	elif not street:
		_box(modal,WHEEL_RECT,Color(0.04,0.08,0.10,0.24))
	var area := Rect2(125,722,1670,318)
	if street:
		area = Rect2(clampf(street_anchor.x - 215,32,1208),street_anchor.y - 251,680,234)
	dialogue_portrait = _picture(modal,Rect2(158,153,760,1234))
	_dialogue_panel(modal,area,street,tv)
	if has_speaker:
		var speaker := _label(modal,Rect2(area.position+Vector2(34,15),Vector2(600,50)),"",36)
		speaker.text = str(NAMES.get(who,who)) if lang == 1 else ("Efy" if who == "EFY" else who)
		speaker.modulate = SMALL_DIALOGUE_INK if street else (Color("#D2E5C7") if tv else Color("#87E9DE"))
	var text_top := 28
	if has_speaker:
		text_top = 64 if street else 86
	var words := _label(modal,Rect2(area.position+Vector2(34,text_top),Vector2(area.size.x-68,area.size.y-text_top-60)),"",37 if street else 40)
	if street:
		words.modulate = SMALL_DIALOGUE_INK
	if tv:
		words.add_theme_font_override("font",tv_font)
		words.add_theme_constant_override("line_spacing", 8)
		words.modulate = Color("#F1F3E4")
	var advance := _button(modal,Rect2(area.end-Vector2(78,58),Vector2(54,48)),"▼",_advance_dialogue.bind(words))
	advance.tooltip_text = tr2("继续","Continue")
	var pose := "站立注视"
	modal.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and advance.visible:
			_advance_dialogue(words)
	)
	var options: Array = block["options"]
	for i in range(block["pages"].size()):
		var page: Dictionary = block["pages"][i]
		if not tv and not street and screen != "wheel" and page["bg"] == "street":
			var street_art := _background("street-day%d" % day)
			if street_art != null:
				back.texture = street_art
		if not str(page["pose"]).is_empty():
			pose = page["pose"]
		_show_dialogue_text(words,page["text"][lang],not street)
		dialogue_portrait.texture = _efy_art(pose) if efy and not page["hide"] else null
		if i + 1 < block["pages"].size() or options.is_empty():
			await dialogue_choice
	if not options.is_empty():
		while words.visible_ratio < 1.0:
			await get_tree().process_frame
		advance.hide()
		var buttons: Array[Button] = []
		for i in range(options.size()):
			var y: float = area.position.y - 12 - 72 * (options.size() - i)
			var button := _button(modal,Rect2(area.get_center().x-445,y,890,64),options[i][lang],_choose.bind(i))
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.add_theme_font_size_override("font_size", 28)
			for state in ["normal", "hover", "pressed"]:
				var style := StyleBoxFlat.new()
				style.bg_color = Color("#F5F0DF") if state == "normal" else Color("#C7EEE4")
				style.set_corner_radius_all(8)
				button.add_theme_stylebox_override(state, style)
				button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", Color("#172B30"))
			buttons.append(button)
		var result: int = await dialogue_choice
		for b in buttons:
			b.hide()
		if result >= 0 and result < block["replies"].size():
			var reply: Dictionary = block["replies"][result]
			_show_dialogue_text(words,reply["text"][lang],not street)
			dialogue_portrait.texture = _efy_art(reply["pose"]) if efy else null
			advance.show()
			await dialogue_choice
	remove_child(modal)
	modal.queue_free()
	modal = null

func _show_dialogue_text(words: Label, content: String, animate: bool) -> void:
	if dialogue_text_tween != null:
		dialogue_text_tween.kill()
	words.text = content
	words.visible_characters = -1
	if animate and not content.is_empty():
		words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		words.visible_characters = 0
		dialogue_text_tween = words.create_tween()
		var count := words.get_total_character_count()
		dialogue_text_tween.tween_property(words,"visible_characters",count,float(count)/46.0)

func _advance_dialogue(words: Label) -> void:
	if words.visible_ratio < 1.0:
		if dialogue_text_tween != null:
			dialogue_text_tween.kill()
		words.visible_characters = -1
		return
	_choose(-1)

func _choose(index: int) -> void:
	dialogue_choice.emit(index)

func _efy_art(pose: String) -> Texture2D:
	return _art("Efy","通讯" if day > 1 else pose)

func _art(who: String, pose: String) -> Texture2D:
	var path := "res://portraits/%s_%s.png" % [who,pose]
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _street() -> void:
	_reset_screen("street")
	_label(scene_ui,Rect2(75,70,700,90),_day_label(),55)
	var list := ["乌龟","狗"] if day == 2 else ["食蚁兽","狐狸"]
	for i in range(2):
		var who: String = list[i]
		var foot: Vector2 = [Vector2(625,928),Vector2(1480,884)][i]
		var bounds := Rect2(foot-Vector2(107,308),Vector2(214,308))
		var sprite := _picture(scene_ui,bounds)
		sprite.texture = _art(who,"待机")
		if sprite.texture != null:
			var image_size := sprite.texture.get_size()
			var visible_size := image_size * minf(bounds.size.x/image_size.x,bounds.size.y/image_size.y)
			bounds = Rect2(foot-Vector2(visible_size.x/2,visible_size.y),visible_size)
			sprite.position = bounds.position
			sprite.size = bounds.size
		var hit := _button(scene_ui,bounds,"",_street_talk.bind(who,Vector2(bounds.get_center().x,bounds.position.y)))
		hit.tooltip_text = str(NAMES.get(who,who)) if lang == 1 else who
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	_button(scene_ui,Rect2(848,748,355,82),tr2("进入工作间","Enter Workroom"),_shift)

func _street_talk(who: String, anchor: Vector2) -> void:
	await _talk("s%d_%s" % [day,who],anchor)

func _day_label() -> String:
	return tr2("第 %d 天","DAY %02d") % day

func _shift() -> void:
	phase = "briefing"
	visitor = 0
	income = 0
	spend = 0
	spins = 0
	round_number = 0
	drop_y = 0
	rotation_angle = 0
	_reset_screen("wheel")
	var day_display := _label(scene_ui,Rect2(62,24,380,80),_day_label(),50)
	day_display.modulate = Color("#213640")
	portrait = _picture(scene_ui,CUSTOMER_AREA)
	bubble_panel = _dialogue_panel(scene_ui,Rect2(28,144,494,140),true)
	bubble = _label(scene_ui,Rect2(52,154,446,118),"",30)
	bubble.modulate = SMALL_DIALOGUE_INK
	var console_title := _label(scene_ui,Rect2(1416,126,455,65),tr2("操作台","Operator Console"),43)
	status = _label(scene_ui,Rect2(1416,215,455,103),"",30)
	selection = _label(scene_ui,Rect2(1416,318,443,124),"",58)
	selection.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selection.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selection.add_theme_font_override("font",tv_font)
	previous = _button(scene_ui,Rect2(1416,468,213,66),"◀",_select.bind(-1))
	next = _button(scene_ui,Rect2(1646,468,213,66),"▶",_select.bind(1))
	action = _button(scene_ui,Rect2(1416,554,443,77),"",_action)
	ledger = _label(scene_ui,Rect2(1416,679,455,305),"",29)
	for console_label in [console_title, status, selection, ledger]:
		console_label.modulate = Color("#213640")

	_refresh()
	if day == 1:
		await _sequence(["操作指导","Efy 解释倒计时"])
	else:
		await _sequence(["打招呼%d" % day, ("第一天" if day == 2 else "第二天")+("完成目标" if prior_met else "未完成目标"),"操作指导%d" % day])
	_arrive()

func _who() -> String:
	return QUEUE[day-1][visitor]

func _visit() -> String:
	return "%d%s" % [day,_who()]

func _customer_line(key: String) -> void:
	var block: Dictionary = data["blocks"][key]
	var page: Dictionary = block["pages"][0]
	bubble.text = page["text"][lang]
	_set_customer_pose(page["pose"] if page["pose"] != "" else "待机")

func _set_customer_pose(pose: String) -> void:
	portrait.texture = _art(_who(),pose)
	if portrait.texture != null:
		var texture_size := portrait.texture.get_size()
		var fit := minf(CUSTOMER_AREA.size.x / texture_size.x,CUSTOMER_AREA.size.y / texture_size.y)
		portrait.size = texture_size * fit
		portrait.position = CUSTOMER_AREA.end - Vector2((CUSTOMER_AREA.size.x + portrait.size.x) / 2,portrait.size.y)

func _arrive() -> void:
	phase = "entering"
	round_number = 0
	stamp_given = false
	drop_y = 0
	bubble.text = ""
	_set_customer_pose("待机")
	var rest := portrait.position
	portrait.position = rest - Vector2(75,0)
	portrait.modulate.a = 0
	_refresh()
	var arrival := create_tween().set_parallel()
	arrival.tween_property(portrait,"position",rest,0.42)
	arrival.tween_property(portrait,"modulate:a",1.0,0.42)
	await arrival.finished
	await get_tree().create_timer(1.0).timeout
	_customer_line(_visit()+"入场")
	phase = "pay"
	_refresh()

func _process(delta: float) -> void:
	if phase == "select":
		remaining -= delta
		if remaining <= 0:
			_spin(0)
		else:
			_refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(modal) or screen != "wheel":
		return
	if event.is_action_pressed("ui_left"):
		_select(-1)
	elif event.is_action_pressed("ui_right"):
		_select(1)
	elif event.is_action_pressed("ui_accept"):
		_action()

func _prize(i: int) -> String:
	return EN[i] if lang == 1 else ZH[i]

func _budget(i: int) -> bool:
	return income - spend - COST[i] >= -20

func _available(i: int) -> bool:
	return i != 7 and _budget(i) and not (i == 6 and day >= 2 and stamp_given)

func _select(direction: int) -> void:
	if phase != "select":
		return
	for j in range(8):
		selected = posmod(selected + direction,8)
		if selected == 7 or _available(selected):
			break
	if selected == 7 and not jackpot_seen:
		jackpot_seen = true
		phase = "notice"
		_refresh()
		await _talk("任何时候，玩家首次选择最终大奖")
		phase = "select"
	_refresh()

func _action() -> void:
	match phase:
		"pay","again":
			income += 10
			round_number += 1
			selected = 0
			drop_y = 0
			remaining = 10
			phase = "select"
			_refresh()
		"select":
			if _available(selected):
				_spin(selected)

func _spin(result: int) -> void:
	selected = result
	phase = "lever"
	var special := _visit()+"第一次开始转盘"
	_customer_line(special if round_number == 1 and data["blocks"].has(special) else _visit()+"开始转盘")
	_refresh()
	var gesture := create_tween()
	var rest_y := portrait.position.y
	gesture.tween_property(portrait,"position:y",rest_y - 18.0,0.20)
	gesture.tween_property(portrait,"position:y",rest_y,0.28)
	await gesture.finished
	_set_customer_pose("待机")
	phase = "spin"
	effect.stream = load("res://Oel-Wheel-Spin.wav")
	effect.play()
	_refresh()
	var goal: float = rotation_angle + 2*TAU + fposmod(-result*STEP-rotation_angle,TAU)
	var tween := create_tween()
	tween.tween_method(_angle,rotation_angle,goal,2.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await tween.finished
	rotation_angle = fposmod(rotation_angle,TAU)
	if result != 0:
		var delivery := create_tween()
		delivery.tween_method(_drop,1.0,100.0,0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await delivery.finished
	spins += 1
	spend += COST[result]
	stamp_given = stamp_given or result == 6
	var route: Array = data["routes"]["%s:%d:%d" % [_visit(),round_number,result]]
	_customer_line(route[0])
	phase = "again" if route[1] else "leave"
	_refresh()
	if phase == "leave":
		await get_tree().create_timer(5.0).timeout
		await _leave()

func _leave() -> void:
	phase = "between"
	portrait.texture = null
	bubble.text = ""
	drop_y = 0
	_refresh()
	await get_tree().create_timer(0.65).timeout
	visitor += 1
	if visitor < QUEUE[day-1].size():
		_arrive()
	else:
		await _settlement()

func _angle(value: float) -> void:
	rotation_angle = value
	queue_redraw()

func _drop(value: float) -> void:
	drop_y = value
	queue_redraw()

func _target() -> String:
	var line: String = [tr2("至少 6 次","6 spins"),tr2("6 次或净利润 ≥ 0","6 spins or net profit ≥ 0"),tr2("6 次且净利润 ≥ 10","6 spins and net profit ≥ 10")][day-1]
	return line

func _refresh() -> void:
	bubble_panel.visible = not bubble.text.is_empty()
	var choosing := phase == "select"
	previous.disabled = not choosing
	next.disabled = not choosing
	action.visible = phase != "leave"
	action.disabled = phase not in ["pay","again","select"] or (choosing and not _available(selected))
	selection.text = _prize(selected) if phase in ["select","notice","lever","spin","again","leave"] else ""
	var caption := ""
	var info := ""
	match phase:
		"pay","again": caption = tr2("收取 10 临币","Collect 10 Credits")
		"select":
			info = tr2("准备中 · %d 秒","Loading · %d s") % ceili(remaining)
			caption = tr2("大奖已锁定","Jackpot Locked") if selected == 7 else tr2("确认奖项","Confirm Prize")
		"lever": info = tr2("顾客正在拉杆","Customer Pulls the Lever")
		"spin": info = tr2("转盘转动中","Spinning…")
	action.text = caption
	status.text = info
	var forecast := ""
	if choosing:
		forecast = "\n"+tr2("预计净利润","Projected net")+"  %d  (−%d)" % [income-spend-COST[selected],COST[selected]]
	ledger.text = tr2("收入 %d · 奖品成本 %d\n净利润 %d · 次数 %d\n亏损上限：20 临币\n目标：%s","Receipts %d · Prize cost %d\nNet profit %d · Spins %d\nLoss limit: 20 credits\nTarget: %s") % [income,spend,income-spend,spins,_target()] + forecast
	queue_redraw()

func _settlement() -> void:
	var profit := income - spend
	match day:
		1: prior_met = spins >= 6
		2: prior_met = spins >= 6 or profit >= 0
		3: prior_met = spins >= 6 and profit >= 10
	_reset_screen("settlement")
	_label(scene_ui,Rect2(290,220,1300,105),tr2("每日结算","Shift Summary")+" · "+_day_label(),65)
	_label(scene_ui,Rect2(298,367,1200,350),tr2("付费次数 %d\n净利润 %d\n目标：%s\n%s","Paid spins %d\nNet profit %d\nTarget: %s\n%s") % [spins,profit,_target(),tr2("达标","Target met") if prior_met else tr2("未达标","Target missed")],45)
	_button(scene_ui,Rect2(300,760,450,80),tr2("继续","Continue"),_choose.bind(0))
	await dialogue_choice
	if day < 3:
		await _tv()
		day += 1
		_street()
	else:
		await _sequence(["结局","第三天完成目标" if prior_met else "第三天未完成目标"])
		if prior_met:
			await _tv()
			await _talk("旁白游戏尾声")
		_reset_screen("ending")
		_label(scene_ui,Rect2(280,290,1400,170),tr2("未竟之路","The Unfinished Road") if prior_met else tr2("无明之路","The Unlit Road"),85)
		_button(scene_ui,Rect2(290,570,480,82),tr2("返回标题","Back to Title"),_title)

func _set_music(player: AudioStreamPlayer, path: String, volume: float) -> void:
	var stream := (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
	player.stream = stream
	player.volume_db = volume

func _tv() -> void:
	soundtrack.stream_paused = true
	tv_music.play()
	await _talk("tv%d" % day)
	tv_music.stop()
	soundtrack.stream_paused = false

func _draw() -> void:
	if screen != "wheel":
		return
	draw_circle(CENTER,RADIUS+15,Color("#293D48"))
	for i in range(8):
		var angle := -PI/2 + STEP*i + rotation_angle
		var points := PackedVector2Array([CENTER])
		for j in range(33):
			points.append(CENTER + Vector2.from_angle(angle - STEP/2 + STEP*j/32.0)*RADIUS)
		var tint := Color(COLORS[i])
		if phase in ["notice","select"] and i != 7 and not _available(i):
			tint = tint.lerp(Color("#52616A"),0.77)
		draw_colored_polygon(points,tint)
		points.append(CENTER)
		var marked := phase in ["notice","select","again","leave"] and selected == i
		draw_polyline(points,Color.WHITE if marked else Color("#14232A"),5.0 if marked else 2.0,true)
		var label_at := CENTER + Vector2.from_angle(angle)*262
		draw_set_transform(label_at,angle+PI/2)
		var title := _prize(i)
		var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
		draw_string(font,Vector2(-width/2,8),title,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("#14232A"))
		draw_set_transform(Vector2.ZERO)
	draw_circle(CENTER,35,Color("#14232A"))
	var tip := CENTER+Vector2(0,-RADIUS+19)
	draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-22,-45),tip+Vector2(22,-45)]),Color("#FFCC85"))
	if drop_y > 0:
		var prize := Rect2(311,810+drop_y*0.96,58,34)
		draw_rect(prize,Color(COLORS[selected]))
		draw_rect(prize,Color("#38271B"),false,2.0)
