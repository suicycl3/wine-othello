## 技を使うときのカットイン。ロゼの酔いで絵と盛り上がり方が3段階に変わる。
## 絵は assets/cutin/<技>_<段階>。帯の色、紙吹雪、泡はここで描く。
extends Control

signal finished

const Match := preload("res://scripts/match.gd")
const Art := preload("res://scripts/art.gd")
const Opponent := preload("res://scripts/opponent.gd")

const DIR := "res://assets/cutin/"
const DURATION := 1.9
const BAND := Rect2(0, 140, 1280, 440)
const STYLE := {
	"toast": {
		"colors": [Color(0.96, 0.56, 0.2), Color(0.96, 0.3, 0.5)],
		"titles": ["かんぱーい！", "かんぱ〜い♪", "かんぱぁ〜い！！"],
		"note": "この手で相手が飲む量が2倍",
	},
	"bottomless": {
		"colors": [Color(0.24, 0.12, 0.45), Color(0.62, 0.14, 0.5)],
		"titles": ["底なし！", "まだまだ飲むよ〜", "とまんないっ！！"],
		"note": "2回続けて打つ",
	},
	"pour": {
		"colors": [Color(0.5, 0.05, 0.17), Color(0.88, 0.28, 0.38)],
		"titles": ["もーらい！", "注ぎ替え〜♪", "それ、あたしのぉ！"],
		"note": "グラス1つを自分の色に",
	},
}
## プレイヤーが注ぎ替えるときは、ロゼは取られる側
const PLAYER_POUR_TITLES := ["いただき！", "いただき〜♪", "いただきぃ！！"]

## いま出している技と段階（テスト用にも使う）
var skill := ""
var stage := 0

var _clock := 0.0
var _pace := 1.0
var _band: Control
var _fx: Control
var _title: Label
var _bits: Array = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


## _init で止めても ready で有効に戻るので、ここで止める
func _ready() -> void:
	set_process(false)


static func stage_of(drunk: float) -> int:
	if drunk >= Match.DRUNK_AT:
		return 2
	return 1 if drunk >= Match.TIPSY_AT else 0


## 再生して、終わる（か飛ばされる）まで待つ。drunk はロゼの酔い。
func play(id: String, by_player: bool, drunk: float, pace := 1.0) -> void:
	cancel()
	skill = id
	stage = stage_of(drunk)
	_pace = maxf(pace, 0.001)
	_clock = 0.0
	_build(by_player)
	visible = true
	set_process(true)
	_animate()
	await finished


func cancel() -> void:
	if visible:
		_close()


func _close() -> void:
	visible = false
	set_process(false)
	finished.emit()


func _process(delta: float) -> void:
	_clock += delta / _pace
	if _clock >= DURATION:
		_close()
		return
	_animate()


## クリックか Esc で飛ばす
func _gui_input(event: InputEvent) -> void:
	accept_event()
	if visible and event is InputEventMouseButton and event.pressed:
		_close()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _animate() -> void:
	var enter := ease(clampf(_clock / 0.22, 0.0, 1.0), 0.3)
	var leave := clampf((_clock - (DURATION - 0.2)) / 0.2, 0.0, 1.0)
	_band.position.x = BAND.position.x - BAND.size.x * (1.0 - enter) + BAND.size.x * leave * leave
	modulate.a = 1.0 - leave
	var pop := clampf((_clock - 0.2) / 0.25, 0.0, 1.0)
	_title.scale = Vector2.ONE * (1.0 + 0.6 * (1.0 - ease(pop, 0.3)))
	_title.modulate.a = pop
	# 酔っているほど文字がふらつく
	_title.rotation = -0.05 + sin(_clock * 9.0) * 0.035 * stage
	_fx.queue_redraw()


func _build(by_player: bool) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var style: Dictionary = STYLE[skill]
	var titles: Array = style.titles
	if by_player and skill == "pour":
		titles = PLAYER_POUR_TITLES

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.0, 0.04, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_band = Control.new()
	_band.position = BAND.position
	_band.size = BAND.size
	_band.clip_contents = true
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_band)
	var gradient := Gradient.new()
	gradient.set_color(0, style.colors[0])
	gradient.set_color(1, style.colors[1])
	var back := GradientTexture2D.new()
	back.gradient = gradient
	back.fill_to = Vector2(1.0, 0.6)
	_picture(back, Rect2(Vector2.ZERO, BAND.size), TextureRect.STRETCH_SCALE)

	_picture(Art.find(DIR + "%s_%d" % [skill, stage]), Rect2(Vector2.ZERO, BAND.size),
			TextureRect.STRETCH_KEEP_ASPECT_COVERED)

	_scatter()
	_fx = Control.new()
	_fx.size = BAND.size
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	_band.add_child(_fx)

	for y in [-8.0, BAND.size.y + 2.0]:
		var edge := ColorRect.new()
		edge.color = Color(1.0, 0.86, 0.5)
		edge.position = Vector2(0, BAND.position.y + y)
		edge.size = Vector2(BAND.size.x, 6)
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(edge)

	var skill_name := tr(Match.SKILLS[skill].name)
	var owned_by := tr("あなたの%s") % skill_name if by_player else tr("%sの%s") % [tr(Opponent.NAME), skill_name]
	var owner_label := _caption(owned_by,
			26, Rect2(640, 165, 600, 40))
	owner_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.75))
	_title = _caption(titles[stage], 64, Rect2(600, 215, 660, 100))
	_title.pivot_offset = _title.size * 0.5
	_caption(style.note, 24, Rect2(640, 525, 600, 36))
	_caption(tr("クリックでスキップ"), 18, Rect2(440, 600, 400, 30))


func _picture(texture: Texture2D, rect: Rect2, stretch: int) -> void:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = stretch
	picture.position = rect.position
	picture.size = rect.size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(picture)


func _caption(text: String, font_size: int, rect: Rect2) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.22, 0.02, 0.1))
	label.add_theme_constant_override("outline_size", maxi(font_size / 5, 6))
	add_child(label)
	return label


## 紙吹雪と泡。酔っているほど多い。
func _scatter() -> void:
	_bits.clear()
	var palette := [Color(1.0, 0.9, 0.45), Color(1, 1, 1), Color(1.0, 0.6, 0.75), Color(0.65, 0.95, 1.0)]
	for i in [45, 80, 130][stage]:
		_bits.append({"at": Vector2(randf() * BAND.size.x, randf() * BAND.size.y),
				"speed": randf_range(40.0, 170.0), "size": randf_range(4.0, 11.0),
				"color": palette.pick_random(), "bubble": randf() < 0.4, "phase": randf() * TAU})


func _draw_fx() -> void:
	for bit in _bits:
		var rise: float = -1.0 if bit.bubble else 1.0
		var at: Vector2 = bit.at
		at.y = fposmod(at.y + rise * bit.speed * _clock, BAND.size.y)
		at.x += sin(_clock * 4.0 + bit.phase) * 12.0
		var color: Color = bit.color
		if bit.bubble:
			_fx.draw_arc(at, bit.size, 0.0, TAU, 20, Color(color, 0.8), 2.0, true)
		else:
			_fx.draw_set_transform(at, _clock * 5.0 + bit.phase)
			_fx.draw_rect(Rect2(-bit.size * 0.5, -bit.size * 0.25, bit.size, bit.size * 0.5), color)
			_fx.draw_set_transform(Vector2.ZERO)
