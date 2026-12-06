## ランが終わったあとのリザルト画面。記録は run.history などから作る。
extends CenterContainer

const Match := preload("res://scripts/match.gd")
const Run := preload("res://scripts/run.gd")
const Locales := preload("res://scripts/locales.gd")
const Story := preload("res://scripts/story.gd")
const Opponent := preload("res://scripts/opponent.gd")

const GOLD := Color(1.0, 0.8, 0.35)
const PINK := Color(1.0, 0.65, 0.7)
const REASONS := {"knockout": "酔いつぶし", "count": "枚数", "sober": "同数・素面", "draw": "同数"}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


## buttons は [[文言, 呼び出し先], ...]
func open(run, cleared: bool, buttons: Array, date := "") -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.03, 0.05, 0.95)
	style.border_color = Color(0.72, 0.55, 0.28)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(900, 0)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	_text(box, tr("リザルト") if date == "" else tr("リザルト　%s") % date, 30, GOLD)
	var wins: int = run.history.filter(func(h): return h.winner == Match.RED).size()
	var headline: String = tr("%sクリア！") % tr(Story.NIGHTS[run.level]) if cleared \
			else tr("%s　%d杯目で終了") % [tr(Story.NIGHTS[run.level]), run.index + 1]
	_text(box, tr("%s（酔度%d）　%d勝") % [headline, run.level, wins], 22)

	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	for heading in ["勝負", "盤", "結果", "赤 － 白", "あなたの酔い", "飲ませた", "飲んだ"]:
		_text(grid, heading, 14, Color(1, 1, 1, 0.6))
	var given := 0
	var taken := 0
	var skills := 0
	for h in run.history:
		var outcome := "引き分け"
		var color := Color.WHITE
		if h.winner == Match.RED:
			outcome = tr("勝ち（%s）") % tr(REASONS[h.reason])
			color = GOLD
		elif h.winner == Match.WHITE:
			outcome = tr("負け（%s）") % tr(REASONS[h.reason])
			color = PINK
		_text(grid, tr(Story.STAGES[h.index].title), 16)
		_text(grid, "%d×%d" % [h.size, h.size], 16)
		_text(grid, outcome, 16, color)
		_text(grid, tr("%d － %d") % h.count, 16)
		_text(grid, "%d%%" % h.drunk[0], 16)
		_text(grid, tr("%d杯") % h.drank[1], 16)
		_text(grid, tr("%d杯") % h.drank[0], 16)
		given += h.drank[1]
		taken += h.drank[0]
		skills += h.skills

	_text(box, tr("合計　飲ませた %d杯　飲んだ %d杯　技 %d回　チーズ %d個") % [given, taken, skills, run.cheese_eaten], 18)
	var rewards := _text(box, tr("もらったご褒美: %s") % (tr("、").join(run.rewards.map(Run.reward_label)) if run.rewards else tr("なし")), 15)
	rewards.autowrap_mode = Locales.wrap_mode()
	_text(box, tr("%s「%s」") % [tr(Opponent.NAME),
			tr("楽しかった〜！ また飲もうね〜") if cleared else tr("惜しかったね〜。また飲もうね〜")], 18, PINK)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for entry in buttons:
		var button := Button.new()
		button.text = entry[0]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(260, 46)
		button.add_theme_font_size_override("font_size", 18)
		button.pressed.connect(entry[1], CONNECT_DEFERRED)
		row.add_child(button)
	visible = true


func _text(parent: Control, text: String, font_size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if not parent is GridContainer:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label
