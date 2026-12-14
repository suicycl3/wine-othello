## ゲーム進行とUI
extends Node

const Match := preload("res://scripts/match.gd")
const Othello := preload("res://scripts/othello.gd")
const AI := preload("res://scripts/ai.gd")
const RoomView := preload("res://scripts/room_view.gd")
const Opponent := preload("res://scripts/opponent.gd")
const Run := preload("res://scripts/run.gd")
const BoardView := preload("res://scripts/board_view.gd")
const SaveData := preload("res://scripts/save_data.gd")
const Story := preload("res://scripts/story.gd")
const ResultView := preload("res://scripts/result_view.gd")
const Cutin := preload("res://scripts/cutin.gd")
const Art := preload("res://scripts/art.gd")
const Sound := preload("res://scripts/sound.gd")
const Credits := preload("res://scripts/credits.gd")
const Locales := preload("res://scripts/locales.gd")

const PLAYER := Othello.RED
const CPU := Othello.WHITE
## 短縮のカットインの速さ（通常に対する時間の倍率）
const CUTIN_SHORT := 0.45
## 対戦履歴の1ページの件数
const HISTORY_PAGE := 6
## 居酒屋の絵の、透けた縁の後ろに敷く色
const IZAKAYA_EDGE := Color(0.07, 0.035, 0.025)
const SCREEN := Vector2(1280, 720)
## 一枚絵を画面いっぱいに出すとき、はみ出す縦のうち上側で切る割合
const REWARD_CROP := 0.1
const TITLE_CROP := 0.15
const NOTICE_CROP := 0.4
## 裏返しの音が最大（音程の上がり幅 +0.10、音量 +4 dB）になる枚数
const FLIP_FULL := 9
## 一枚絵のタイトルで、メニューを置く右側の場所とパネルの幅
const TITLE_MENU := Rect2(790, 60, 470, 600)
const TITLE_MENU_WIDTH := 440.0

## 遊び方の各ページ。見出しと本文（本文は RULES_LINES 行まで）。
const RULES: Array[Dictionary] = [
	{"title": "基本はオセロ", "text": """相手のグラスをはさむと、自分の色に変わる。
裏返されたグラスは、持ち主が飲み干す。
飲むほど「酔い」がたまっていく。

【勝ち方】
・相手の酔いを100%にして、酔いつぶす
・つぶれないまま終局したら、グラスが多い方
　（同じ数なら、酔っていない方）

置ける場所がないときはパス。"""},
	{"title": "酔うとどうなる？", "text": """少し酔うと技が使える。酔いすぎると危ない。

30%〜　技が順に使えるようになる
80%〜　置ける場所のヒントが消える
100%　　酔いつぶれて負け

酔うほど視界がゆれて、二重に見える。
ロゼも酔うほど打ち間違える。
あなたの酔いは左下、ロゼの酔いは左上に出る。"""},
	{"title": "技", "text": """左下のボタンで選んでから打つ。1手番に1つ。
使うと酔いが増え、数ターン使えない（CT）。

乾杯（30%〜・酔い+3%・CT2）
　この手でロゼが飲む量が2倍
底なし（50%〜・酔い+15%・CT3）
　2回続けて打てる
注ぎ替え（70%〜・酔い+12%・CT3）
　角以外の相手のグラス1つを奪ってから打つ"""},
	{"title": "六杯勝負", "text": """ロゼと6回対戦して、全部勝てばクリア。
1回でも負けたら終了。引き分けは再戦。

・最初に使える技は「乾杯」だけ
・勝つたびに、ご褒美を1つ選んで強くなる
・酔いは一部が次の対戦に残る
・途中でやめても「続きから」で再開できる

クリア後は、やりこみ用の「酔度」が選べる。
「単発」は1回だけの対戦で、技が全部使える。"""},
	{"title": "操作", "text": """左クリック　　　グラスを置く・ボタンを押す
マスに合わせる　飲ませる量が分かる
右クリック／Esc　選んだ技を取り消す

ロゼが技を使うときは、前の手番に予告が出る。
カットインはクリックで飛ばせる。
（タイトルの「設定」で短縮やなしも選べる）"""},
]
const RULES_LINES := 10

## 起動時の注意書き
const NOTICE := """お酒は楽しく、ほどほどに！

・お酒は20歳になってから
・無理に飲まない、飲ませない
・合間にお水もわすれずに
・飲んだら運転しない

このゲームはフィクションです。
ロゼの飲み方は、まねしないでね。"""

enum State { PLAYER_TURN, BUSY, OVER }

var game: Match
var state := State.BUSY
var board_size := 6
## 次の対局の先手。対局ごとに交代する。
var next_first := PLAYER
## プレイヤーが選んでいる技（なければ空文字）
var selected := ""
var skill_used := false
## ロゼが次の手番で使うと予告した技
var cpu_plan := ""
## 挑戦中のラン。単発の対局では null。
var run: Run
## テストから短縮できる待ち時間の倍率
var pace := 1.0
## テストでは本番の保存を壊さないように差し替える
var save_path := "user://save.cfg"
var save: SaveData
## 技のあとで同じ手番を続けているか
var _same_turn := false
## いまの対局で、あなたのグラスが白ワインか
var player_white := false
var _titles := {}
var _log_panel: PanelContainer
var _log_text: RichTextLabel
var _log_button: Button
var _log_open := false

var _view := RoomView.new()
var _sound := Sound.new()
var _opponent := Opponent.new()
var _first := PLAYER
var _generation := 0
var _speech: Label
var _plan_label: Label
var _status: Label
var _rule_label: Label
var _bars := {}
var _counts := {}
var _skill_buttons := {}
var _dialog: PanelContainer
var _dialog_area: CenterContainer
var _dialog_label: Label
var _dialog_box: VBoxContainer
var _item_button: Button
var _title_button: Button
var _preview: Label
var _progress: Label
var _next_unlock: Label
var _foe_skills: Label
var _hud: Array[Control] = []
var _bubble: Control
var _backdrop: Control
## タイトルとご褒美の一枚絵
var _picture: Control
var _picture_art: TextureRect
var _result: ResultView
var _cutin: Cutin
var _hover := Vector2i(-1, -1)
var _drunk_material := ShaderMaterial.new()
var _shown_amount := 0.0
var _reaction := ""
var _reaction_until := 0.0
var _clock := 0.0


func _ready() -> void:
	add_child(_view)
	add_child(_sound)
	save = SaveData.new(save_path)
	Locales.apply(save.language if save.language != "" else Locales.detect())
	_sound.apply(save.volume, save.muted)
	_build_ui()
	show_notice()


func _process(delta: float) -> void:
	_clock += delta
	_shown_amount = move_toward(_shown_amount, game.drunk[PLAYER] / Match.DRUNK_MAX, delta * 0.5)
	_drunk_material.set_shader_parameter("amount", _shown_amount)
	_view.set_opponent(_expression(), game.drunk[CPU] / Match.DRUNK_MAX)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _view.cell_at(event.position)
		_view.set_cursor(_hover if state == State.PLAYER_TURN else Vector2i(-1, -1))
		_update_preview()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and state == State.PLAYER_TURN:
			try_player_move(_view.cell_at(event.position))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_skill()
	elif event.is_action_pressed("ui_cancel"):
		cancel_skill()


func cancel_skill() -> void:
	if state == State.PLAYER_TURN and selected != "":
		select_skill(selected)


## 置く前に、何杯飲ませることになるかを見せる。酔ってヒントが消えると出ない。
func _update_preview() -> void:
	_preview.text = ""
	if state != State.PLAYER_TURN or game.drunk[PLAYER] >= game.hint_lost_at:
		return
	if selected == "pour":
		if _hover in game.pour_targets(PLAYER):
			_preview.text = tr("このグラスを奪う　%sが1杯") % tr(Opponent.NAME)
		return
	var glasses: int = game.board.flips_for(_hover, PLAYER).size()
	if glasses == 0:
		return
	if selected == "toast":
		glasses *= 2
	var gain := minf(game.intake(CPU, glasses), Match.DRUNK_MAX - game.drunk[CPU])
	_preview.text = tr("ここに置くと %d杯飲ませる（+%d%%）") % [glasses, roundi(gain)]


## 起動して最初に出す、お酒との付き合い方の注意書き。絵があれば左に出して、文章は右へ寄せる。
func show_notice() -> void:
	_prepare(Match.new(6))
	_show_hud(false)
	_show_dialog(NOTICE, [["わかった！　はじめる", open_title]], 20, true)
	if _show_picture("res://assets/notice/notice", NOTICE_CROP):
		_place_dialog(TITLE_MENU, TITLE_MENU_WIDTH)


## タイトル画面。背後には開始前の盤と部屋だけを見せる。
func open_title() -> void:
	run = null
	_prepare(Match.new(6))
	_show_hud(false)
	var options := []
	var text := tr("ワインオセロ")
	if not save.run.is_empty():
		var data: Dictionary = save.run.run
		options.append([tr("続きから（%s　%d杯目）") % [tr(Story.NIGHTS[data.level]), data.index + 1], continue_run])
	options.append(["六杯勝負" if save.level == 0 else tr("六杯勝負（%s・酔度%d）") % [tr(Story.NIGHTS[save.level]), save.level],
			start_run if save.run.is_empty() else confirm_new_run])
	if save.unlocked > 0:
		options.append([tr("もっと遊ぶ人向け: 酔度%s　切り替え") % (tr("なし") if save.level == 0 else str(save.level)),
				cycle_level])
		if save.level > 0:
			text += tr("\n酔度%d\n%s%s") % [save.level, tr(Run.LEVEL_TEXT[save.level]),
					tr("\n（下の酔度の条件も有効）") if save.level > 1 else ""]
	options.append([["単発 6×6", new_game.bind(6)], ["単発 8×8", new_game.bind(8)]])
	var extra := [["遊び方", show_rules]]
	if not save.records.is_empty():
		extra.append(["対戦履歴", show_history.bind(0)])
	if not save.seen_pictures().is_empty():
		extra.append(["思い出", show_memories])
	options.append(extra)
	var last := [["設定", show_settings]]
	if not Credits.ENTRIES.is_empty():
		last.append(["クレジット", show_credits])
	last.append(["ゲームを終了", quit_game])
	options.append(last)
	_show_dialog(text, options, 18 if save.unlocked > 0 else 26, true)
	_sound.play_bgm("title")
	# 絵があるときは、左にいるロゼを隠さないようにメニューを右へ寄せる
	if _show_picture("res://assets/title/" + save.title_key(), TITLE_CROP):
		_place_dialog(TITLE_MENU, TITLE_MENU_WIDTH)


## 見たことのあるご褒美の絵を選ぶ
func show_memories() -> void:
	_prepare(Match.new(6))
	_show_hud(false)
	var seen := save.seen_pictures()
	var options := []
	for index in seen:
		var when := tr("最後の結末") if index == Story.FINAL_PICTURE else tr("%d杯目") % (index + 1)
		options.append([tr("%s　%s") % [when, tr(Story.PICTURES[index].title)], show_memory.bind(index)])
	options.append(["タイトルへ", open_title])
	_show_dialog(tr("思い出　%d / %d") % [seen.size(), Story.PICTURES.size()], options, 22)
	if _show_picture("res://assets/title/" + save.title_key(), TITLE_CROP):
		_place_dialog(TITLE_MENU, TITLE_MENU_WIDTH)


func show_memory(index: int) -> void:
	_prepare(Match.new(6))
	_show_hud(false)
	_show_reward(index, "%s\n%s" % [tr(Story.PICTURES[index].title), tr(Story.picture_text(index))],
			[[["思い出へ戻る", show_memories], ["タイトルへ", open_title]]])


## ご褒美の絵を出して、台詞は顔にかからないように下端へ重ねる。絵がなければ文章だけ。
func _show_reward(index: int, text: String, options: Array) -> void:
	var shown := _show_picture("res://assets/reward/" + Story.PICTURES[index].file, REWARD_CROP)
	_show_dialog(text, options, 19 if shown else 22, true)
	if shown:
		_place_dialog(Rect2(190, 510, 900, 200), 660)


## base の画像を画面いっぱいに出す。画像がなければ何もせず false。
func _show_picture(base: String, crop: float) -> bool:
	var texture := Art.find(base)
	_picture.visible = texture != null
	if texture == null:
		return false
	var size := texture.get_size()
	size *= maxf(SCREEN.x / size.x, SCREEN.y / size.y)
	_picture_art.texture = texture
	_picture_art.size = size
	_picture_art.position = Vector2((SCREEN.x - size.x) * 0.5, (SCREEN.y - size.y) * crop)
	return true


func show_rules(page := 0) -> void:
	var rule: Dictionary = RULES[page]
	var move := []
	if page > 0:
		move.append(["前へ", show_rules.bind(page - 1)])
	if page < RULES.size() - 1:
		move.append(["次へ", show_rules.bind(page + 1)])
	# ページを送ってもボタンの位置が動かないように、行数をそろえる
	var rule_text: String = tr(rule.text)
	var body: String = rule_text + "\n".repeat(RULES_LINES - rule_text.get_slice_count("\n"))
	_show_dialog(tr("遊び方 %d/%d　%s\n\n%s") % [page + 1, RULES.size(), tr(rule.title), body],
			[move, ["タイトルへ", open_title]], 18)
	_dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func show_settings() -> void:
	_show_dialog("設定", [["戻る", open_title]], 24)
	var sections := [_language_section(), _volume_section(),
			_choice_section("あなたのワイン（次の対局から）",
					[["red", "赤"], ["white", "白"], ["random", "ランダム"], ["alternate", "交互"]], save.wine, set_wine),
			_choice_section("技のカットイン（クリックで飛ばせる）",
					[["full", "通常"], ["short", "短縮"], ["off", "なし"]], save.cutin, set_cutin)]
	for i in sections.size():
		_dialog_box.add_child(sections[i])
		_dialog_box.move_child(sections[i], i)
	_dialog.reset_size()


## 見出しと、どれか1つを選ぶボタンの列。choices は [[値, 文言], ...]
func _choice_section(heading: String, choices: Array, current: String, choose: Callable) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 6)
	_label(section, heading).add_theme_font_size_override("font_size", 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	section.add_child(row)
	for choice in choices:
		var button := _button(row, choice[1])
		button.toggle_mode = true
		button.button_pressed = choice[0] == current
		button.custom_minimum_size = Vector2(0, 38)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(choose.bind(choice[0]), CONNECT_DEFERRED)
	return section


func set_wine(value: String) -> void:
	save.wine = value
	save.write()
	show_settings()


func set_cutin(value: String) -> void:
	save.cutin = value
	save.write()
	show_settings()


## この対局であなたが白ワインになるかを決める
func _pick_white() -> bool:
	match save.wine:
		"white":
			return true
		"random":
			return randf() < 0.5
		"alternate":
			save.last_white = not save.last_white
			save.write()
			return save.last_white
	return false


## グラスと瓶とパネルの色を合わせる
func _apply_wine(white: bool) -> void:
	player_white = white
	_view.set_wine_swapped(white)
	_titles[PLAYER].text = "あなた（白ワイン）" if white else "あなた（赤ワイン）"
	_titles[CPU].text = "ロゼ（赤ワイン）" if white else "ロゼ（白ワイン）"


## 音量の項目。BGM・SE・ボイスごとに、スライダー（0〜100%）とミュートボタン。
func _volume_section() -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 6)
	var title := _label(section, "音量")
	title.add_theme_font_size_override("font_size", 18)
	for kind in Sound.KINDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		section.add_child(row)
		var name := _label(row, Sound.LABELS[kind])
		name.custom_minimum_size = Vector2(64, 0)
		name.add_theme_font_size_override("font_size", 17)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.value = save.volume[kind] * 100.0
		slider.custom_minimum_size = Vector2(180, 0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(slider)
		var percent := _label(row, "%d%%" % slider.value)
		percent.custom_minimum_size = Vector2(52, 0)
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		percent.add_theme_font_size_override("font_size", 17)
		var mute := _button(row, "ミュート")
		mute.toggle_mode = true
		mute.custom_minimum_size = Vector2(110, 34)
		var show_mute := func(on: bool): mute.text = "ミュート中" if on else "ミュート"
		mute.toggled.connect(show_mute)
		mute.button_pressed = save.muted[kind]
		show_mute.call(mute.button_pressed)
		slider.value_changed.connect(set_volume.bind(kind, percent))
		mute.toggled.connect(set_muted.bind(kind))
		if kind == "se":
			# 離したときに鳴らして、大きさを確かめられるようにする
			slider.drag_ended.connect(func(_changed): _sound.play("click"))
	return section


## 音量を 0〜100 で変えて保存する。percent は表示のラベル。
func set_volume(value: float, kind: String, percent: Label = null) -> void:
	save.volume[kind] = value / 100.0
	_sound.set_volume(kind, save.volume[kind])
	if percent != null:
		percent.text = "%d%%" % value
	save.write()


func set_muted(muted: bool, kind: String) -> void:
	save.muted[kind] = muted
	_sound.set_mute(kind, muted)
	save.write()


## 言語の項目。対応言語（Locales.LIST）ごとのボタン。
func _language_section() -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 6)
	var title := _label(section, "言語 / Language")
	title.add_theme_font_size_override("font_size", 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	section.add_child(row)
	var current := TranslationServer.get_locale().substr(0, 2)
	for entry in Locales.LIST:
		var button := _button(row, entry.name)
		button.toggle_mode = true
		button.button_pressed = entry.code == current
		button.custom_minimum_size = Vector2(0, 38)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(set_language.bind(entry.code), CONNECT_DEFERRED)
	return section


## 言語を切り替えて保存する。文字は作り直すので、設定を開き直す。
func set_language(code: String) -> void:
	save.language = code
	Locales.apply(code)
	_speech.autowrap_mode = Locales.wrap_mode()
	_status.autowrap_mode = Locales.wrap_mode()
	save.write()
	show_settings()


## 第三者の素材のクレジット。名称とリンクだけを出す。
func show_credits() -> void:
	_show_dialog(Credits.text(), [["タイトルへ", open_title]], 20, true)


## ランは手番ごとに保存してあるので、そのまま閉じてよい
func quit_game() -> void:
	get_tree().quit()


## 技のカットイン。設定で切っていれば出さない（技の効果音は鳴らす）。
func _show_cutin(id: String, color: int) -> void:
	_sound.play(id)
	if save.cutin != "off":
		await _cutin.play(id, color == PLAYER, game.drunk[CPU], pace * (CUTIN_SHORT if save.cutin == "short" else 1.0))


## いま終わったランのリザルト。ここからはそのまま次の勝負を始められる。
func show_result() -> void:
	var index := save.last_run_index()
	if index < 0:
		open_title()
		return
	_open_result(save.records[index], [["もう一度、六杯勝負", start_run],
			["対戦履歴", show_history.bind(0)], ["タイトルへ", open_title]])


func _open_result(entry: Dictionary, buttons: Array) -> void:
	_prepare(Match.new(6))
	_show_hud(false)
	var past: Run = Run.from_dict(entry.run)
	_view.set_clutter(past.history.size())
	_result.open(past, entry.cleared, buttons, entry.get("date", ""))


## 終わった対戦の一覧。新しい順に並べる。
func show_history(page: int) -> void:
	if save.records.is_empty():
		open_title()
		return
	_prepare(Match.new(6))
	_show_hud(false)
	var total := save.records.size()
	var pages := ceili(float(total) / HISTORY_PAGE)
	page = clampi(page, 0, pages - 1)
	var options := []
	for n in range(page * HISTORY_PAGE, mini((page + 1) * HISTORY_PAGE, total)):
		var index := total - 1 - n
		options.append([_record_title(save.records[index]), show_record.bind(index, page)])
	var move := []
	if page > 0:
		move.append(["新しい方へ", show_history.bind(page - 1)])
	if page < pages - 1:
		move.append(["古い方へ", show_history.bind(page + 1)])
	if not move.is_empty():
		options.append(move)
	options.append(["タイトルへ", open_title])
	_show_dialog(tr("対戦履歴　%d / %d\n%s") % [page + 1, pages, _record_summary()], options, 18)


## 履歴の1件を開く。page は戻り先の一覧のページ。
func show_record(index: int, page: int) -> void:
	if index < 0 or index >= save.records.size():
		open_title()
		return
	var entry: Dictionary = save.records[index]
	# 履歴は見返すだけの画面なので、対戦を始める導線は置かない
	var back := [["対戦履歴へ戻る", show_history.bind(page)], ["タイトルへ", open_title]]
	if entry.has("run"):
		_open_result(entry, back)
		return
	_prepare(Match.new(6))
	_show_hud(false)
	var h: Dictionary = entry.single
	_show_dialog(tr("%s　単発 %d×%d\n%s\nあなた %d － %s %d\nあなたの酔い %d%%　%sの酔い %d%%\n飲ませた %d杯　飲んだ %d杯　技 %d回") % [
			entry.get("date", ""), h["size"], h["size"], _outcome_text(h.winner, h.reason),
			h["count"][0], tr(Opponent.NAME), h["count"][1], h.drunk[0], tr(Opponent.NAME), h.drunk[1],
			h.drank[1], h.drank[0], h.skills], back, 20)


func _record_title(entry: Dictionary) -> String:
	var date: String = entry.get("date", "")
	var when := date.substr(5) if date != "" else tr("日時なし")
	if entry.has("run"):
		var data: Dictionary = entry.run
		var end: String = tr("クリア") if entry.cleared else tr("%d杯目で終了") % (data.index + 1)
		return tr("%s　六杯勝負 %s　%s") % [when, tr(Story.NIGHTS[data.level]), end]
	var h: Dictionary = entry.single
	return tr("%s　単発 %d×%d　%s") % [when, h["size"], h["size"], _outcome_text(h.winner, h.reason)]


func _outcome_text(winner: int, reason: String) -> String:
	if winner == 0:
		return tr("引き分け")
	return tr("%s（%s）") % [tr("勝ち") if winner == PLAYER else tr("負け"), tr(ResultView.REASONS[reason])]


func _record_summary() -> String:
	var runs := save.records.filter(func(r): return r.has("run"))
	var singles := save.records.filter(func(r): return r.has("single"))
	return tr("六杯勝負 %d回（クリア %d回）　単発 %d局（%d勝 %d敗）") % [
			runs.size(), runs.filter(func(r): return r.cleared).size(), singles.size(),
			singles.filter(func(r): return r.single.winner == PLAYER).size(),
			singles.filter(func(r): return r.single.winner == CPU).size()]


func cycle_level() -> void:
	save.level = (save.level + 1) % (save.unlocked + 1)
	save.write()
	open_title()


func confirm_new_run() -> void:
	_show_dialog("中断中の勝負は消えます", [["新しく始める", start_run], ["戻る", open_title]], 24, true)


func continue_run() -> void:
	var data: Dictionary = save.run
	run = Run.from_dict(data.run)
	match data.phase:
		"start":
			show_intro()
		"reward":
			_prepare(run.create_match())
			open_rewards()
		"turn":
			_prepare(Match.from_dict(data.match), data.get("white", false))
			skill_used = data.used
			cpu_plan = data.plan
			_first = run.first_player()
			_rule_label.text = tr("%s　先手: %s") % [_run_title(), _name_of(_first)]
			_progress.text = _progress_text()
			_speech.text = tr(Story.STAGES[run.index].line)
			state = State.BUSY
			_update_hud()
			if data.same:
				_begin_player_turn(true)
			else:
				_advance(data.turn)


func _run_title() -> String:
	var size: int = run.stage().size
	return tr("%s　%s\n%d×%d") % [tr(Story.NIGHTS[run.level]), tr(Story.STAGES[run.index].title), size, size]


## 六杯のうちどこまで進んだか
func _progress_text() -> String:
	if run == null:
		return ""
	var marks := ""
	for i in Run.STAGES.size():
		marks += "●" if i < run.index else ("◎" if i == run.index else "○")
	return tr("六杯勝負") + tr("　") + marks


## 勝負の合間に知りたい、自分の状態
func _loadout() -> String:
	var names: Array = run.skills.map(func(id): return tr(Match.SKILLS[id].name))
	var text := tr("あなた: 酔い%d%%　技 %s") % [run.drunk, tr("・").join(names)]
	if run.liver > 0:
		text += tr("　肝臓%d") % run.liver
	if run.cheese > 0:
		text += tr("　チーズ%d個") % run.cheese
	return text


## 手番の区切りでランを保存する
func _save_turn(color: int, same_turn: bool) -> void:
	_same_turn = same_turn
	if run == null:
		return
	save.run = {"phase": "turn", "run": run.to_dict(), "match": game.to_dict(), "turn": color,
			"same": same_turn, "used": skill_used, "plan": cpu_plan, "white": player_white}
	save.write()


## 単発の対局。技はすべて使え、酔いは持ち越さない。
func new_game(size := board_size) -> void:
	run = null
	var first := next_first
	next_first = Othello.opponent_of(first)
	_prepare(Match.new(size), _pick_white())
	_begin_match(first, tr("単発　%d×%d") % [size, size])


func start_run() -> void:
	run = Run.new()
	run.level = save.level
	_save_start()
	show_prologue(0)


## その夜の導入を1ページずつ見せる
func show_prologue(page: int) -> void:
	var pages: Array = Story.PROLOGUES[run.level]
	if page >= pages.size():
		show_intro()
		return
	_prepare(run.create_match())
	_show_hud(false)
	var izakaya: bool = page < Story.IZAKAYA_PAGES[run.level]
	_backdrop.visible = izakaya
	var options := [["次へ", show_prologue.bind(page + 1)]]
	if pages.size() > 1:
		options.append(["飛ばす", show_intro])
	options.append(["タイトルへ（自動保存）", open_title])
	_show_dialog(tr("%s　%s\n\n%s") % [tr(Story.NIGHTS[run.level]), tr("居酒屋") if izakaya else tr("ロゼの部屋"), tr(pages[page])],
			options, 20, true)


## 勝負の前の場面
func show_intro() -> void:
	_prepare(run.create_match())
	_show_hud(false)
	_bubble.visible = true
	var stage: Dictionary = Story.STAGES[run.index]
	_speech.text = tr(stage.line)
	var size: int = run.stage().size
	var names: Array = run.opponent_skills().map(func(id): return tr(Match.SKILLS[id].name))
	_show_dialog(tr("%s　%s\n%s\n\n盤 %d×%d　先手 %s　%sの技: %s\n%s") % [
			_progress_text(), tr(stage.title), tr(stage.scene), size, size, _name_of(run.first_player()),
			tr(Opponent.NAME), tr("・").join(names) if names else tr("なし"), _loadout()],
			[["対局を始める", start_run_match], ["タイトルへ（自動保存）", open_title]], 18, true)


func _save_start() -> void:
	save.run = {"phase": "start", "run": run.to_dict()}
	save.write()


func start_run_match() -> void:
	_prepare(run.create_match(), _pick_white())
	_begin_match(run.first_player(), _run_title())


func _prepare(next: Match, white := false) -> void:
	_generation += 1
	_cutin.cancel()
	game = next
	board_size = game.board.size
	state = State.OVER
	selected = ""
	skill_used = false
	cpu_plan = ""
	_shown_amount = game.drunk[PLAYER] / Match.DRUNK_MAX
	_reaction = ""
	_apply_wine(white)
	_view.sync_board(game.board)
	_view.set_clutter(maxi(run.index, run.history.size()) if run != null else 0)
	_view.set_markers([])
	_view.set_cursor(Vector2i(-1, -1))
	_dialog.visible = false
	_result.visible = false
	_backdrop.visible = false
	_picture.visible = false
	_show_hud(true)
	_title_button.visible = true
	_title_button.text = "中断してタイトルへ（自動保存）" if run != null else "タイトルへ（単発は保存しない）"
	_progress.text = _progress_text()
	_rule_label.text = ""
	_status.text = ""
	_preview.text = ""
	_update_hud()


## 対局中だけ必要な表示をまとめて出し入れする
func _show_hud(shown: bool) -> void:
	for control in _hud:
		control.visible = shown
	_log_panel.visible = shown and _log_open


func _begin_match(first: int, title: String) -> void:
	_first = first
	_rule_label.text = tr("%s　先手: %s") % [title, _name_of(first)]
	_progress.text = _progress_text()
	state = State.BUSY
	_sound.play_bgm("match")
	if run != null:
		_speech.text = tr(Story.STAGES[run.index].line)
	else:
		_say("start")
	_advance(first)


## おつまみ（チーズ）を食べる
func use_cheese() -> void:
	if state != State.PLAYER_TURN or run == null or run.cheese <= 0 or game.guard[PLAYER] > 0:
		return
	run.cheese -= 1
	run.cheese_eaten += 1
	game.guard[PLAYER] = Run.CHEESE_TIMES
	game.note("cheese", PLAYER)
	_save_turn(PLAYER, _same_turn)
	_status.text = tr("チーズを食べた。次の%d回は飲む量が半分") % Run.CHEESE_TIMES
	_update_hud()


## ランは保存されているので、いつでもタイトルへ戻れる
func _on_title_pressed() -> void:
	open_title()


## 技の選択を切り替える
func select_skill(id: String) -> void:
	if state != State.PLAYER_TURN or skill_used:
		return
	if selected == id:
		selected = ""
	elif game.can_use(PLAYER, id):
		selected = id
	_refresh_turn()


func try_player_move(p: Vector2i) -> void:
	if state != State.PLAYER_TURN:
		return
	if selected == "pour":
		_player_pour(p)
		return
	if game.board.flips_for(p, PLAYER).is_empty():
		return
	var skill := selected
	var generation := _generation
	selected = ""
	_lock_input()
	if skill != "":
		await _show_cutin(skill, PLAYER)
		if generation != _generation:
			return
	if skill == "bottomless":
		skill_used = true
		game.pay(PLAYER, skill)
		_say("player_bottomless")
	await _do_move(p, PLAYER, skill == "toast")
	if generation != _generation:
		return
	if skill == "bottomless" and not game.is_over() and not game.board.legal_moves(PLAYER).is_empty():
		_begin_player_turn(true)
	else:
		game.end_turn(PLAYER)
		_advance(CPU)


func _player_pour(p: Vector2i) -> void:
	if not p in game.pour_targets(PLAYER):
		return
	var generation := _generation
	selected = ""
	skill_used = true
	_lock_input()
	await _show_cutin("pour", PLAYER)
	if generation != _generation:
		return
	await _do_pour(p, PLAYER)
	if generation != _generation or _check_end():
		return
	_begin_player_turn(true)


## 次の手番を color にして進める。置けなければパス。
func _advance(color: int) -> void:
	if _check_end():
		return
	var generation := _generation
	_save_turn(color, false)
	if game.board.legal_moves(color).is_empty():
		game.note("pass", color)
		game.end_turn(color)
		_update_hud()
		_say("pass_self" if color == CPU else "pass_player")
		_status.text = (tr("%sはパス") % tr(Opponent.NAME)) if color == CPU else tr("置けないのでパス")
		await _wait(1.4)
		if generation != _generation:
			return
		color = Othello.opponent_of(color)
	if color == PLAYER:
		_begin_player_turn()
	else:
		_cpu_turn()


## same_turn は技のあとで同じ手番を続けるとき
func _begin_player_turn(same_turn := false) -> void:
	state = State.PLAYER_TURN
	if not same_turn:
		skill_used = false
	else:
		_save_turn(PLAYER, true)
	selected = ""
	_refresh_turn()


func _refresh_turn() -> void:
	var hints: bool = game.drunk[PLAYER] < game.hint_lost_at
	if selected == "pour":
		_status.text = "注ぎ替える相手のグラスを選んでください"
		_view.set_markers([], game.pour_targets(PLAYER))
	else:
		var text := ("あなたの番（白ワイン）" if player_white else "あなたの番（赤ワイン）") if hints \
				else "あなたの番（酔ってヒントが見えない…）"
		if selected != "":
			text = tr("%s！ 置く場所を選んでください") % tr(Match.SKILLS[selected].name)
		_status.text = text
		_view.set_markers(game.board.legal_moves(PLAYER) if hints else [])
	_update_hud()
	_update_preview()


func _lock_input() -> void:
	state = State.BUSY
	_view.set_markers([])
	_view.set_cursor(Vector2i(-1, -1))
	_preview.text = ""
	_update_hud()


func _cpu_turn() -> void:
	_lock_input()
	var generation := _generation
	_status.text = tr("%sの番（赤ワイン）" if player_white else "%sの番（白ワイン）") % tr(Opponent.NAME)
	await _wait(0.9)
	if generation != _generation:
		return
	var skill := cpu_plan
	cpu_plan = ""
	if skill != "":
		var usable: bool = game.can_use(CPU, skill) and AI.wants(game, CPU, skill)
		_say("use_" + skill if usable else "fizzle")
		if not usable:
			skill = ""
		_update_hud()
		await _wait(1.0)
		if generation != _generation:
			return
	if skill != "":
		await _show_cutin(skill, CPU)
		if generation != _generation:
			return
	if skill == "pour":
		await _do_pour(AI.choose_pour(game, CPU), CPU)
		if generation != _generation or _check_end():
			return
	elif skill == "bottomless":
		game.pay(CPU, skill)
	for i in (2 if skill == "bottomless" else 1):
		if game.is_over() or game.board.legal_moves(CPU).is_empty():
			break
		var depth: int = run.ai_depth() if run != null else AI.DEPTH
		var clumsy: float = run.ai_clumsy() if run != null else 0.0
		var move := AI.choose(game, CPU, skill == "toast", depth, clumsy)
		await _do_move(move, CPU, skill == "toast")
		if generation != _generation:
			return
	game.end_turn(CPU)
	if not game.is_over():
		cpu_plan = AI.plan_skill(game, CPU)
		if cpu_plan != "":
			_say("plan_" + cpu_plan)
			_show_reaction("scheme")
	_advance(PLAYER)


func _do_move(p: Vector2i, color: int, toast := false) -> void:
	var generation := _generation
	var victim := Othello.opponent_of(color)
	var before: float = game.drunk[victim]
	var flipped := game.move(p, color, toast)
	if toast:
		skill_used = true
	var duration := _view.animate_move(p, color, flipped)
	_play_move_sounds(p, flipped)
	await _wait(duration)
	if generation != _generation:
		return
	var glasses := flipped.size() * (2 if toast else 1)
	_react(p, color, glasses, before, game.drunk[victim])
	if toast and color == PLAYER:
		_say("player_toast")
	_status.text = tr("%sが %d 杯飲んだ") % [_name_of(victim), glasses]
	_update_hud()
	await _wait(0.9)


## 置く音と、裏返るグラスの音。裏返りは遠い順に音程を上げて、1列ごとに1回鳴らす。
## 音の数は変えず、裏返した枚数が多いほど音量と音程の上がり幅を増やす。
## 時刻は board_view.animate_move と glass_piece.flip_to の動きに合わせてある。
func _play_move_sounds(p: Vector2i, flipped: Array) -> void:
	_play_later("place", 0.22)
	var distances := []
	for q in flipped:
		var distance := maxi(absi(q.x - p.x), absi(q.y - p.y))
		if not distance in distances:
			distances.append(distance)
	distances.sort()
	var style := flip_style(flipped.size())
	for k in mini(distances.size(), 6):
		_play_later("flip", 0.2 + distances[k] * 0.12 + 0.38, 1.0 + style.step * k, style.gain)


## 裏返した枚数 count に応じた、音程の上がり幅（step）と音量の上乗せ（gain, dB）。
## 1枚で基準（0.07 / 0 dB）、FLIP_FULL 枚以上で最大（0.10 / +4 dB）。
static func flip_style(count: int) -> Dictionary:
	var t := clampf(float(count - 1) / float(FLIP_FULL - 1), 0.0, 1.0)
	return {"step": lerpf(0.07, 0.10, t), "gain": lerpf(0.0, 4.0, t)}


func _play_later(id: String, delay: float, pitch := 1.0, gain_db := 0.0) -> void:
	var generation := _generation
	await get_tree().create_timer(delay * pace).timeout
	if generation == _generation:
		_sound.play(id, pitch, gain_db)


func _do_pour(p: Vector2i, color: int) -> void:
	var generation := _generation
	var victim := Othello.opponent_of(color)
	game.pour(p, color)
	if color == PLAYER:
		_say("player_pour")
		_show_reaction("troubled")
	_status.text = tr("注ぎ替え！ %sが 1 杯飲んだ") % _name_of(victim)
	_update_hud()
	_play_later("flip", 0.48)
	await _wait(_view.animate_pour(p, color))
	if generation != _generation:
		return
	await _wait(0.6)


func _name_of(color: int) -> String:
	return tr("あなた") if color == PLAYER else tr(Opponent.NAME)


func _react(p: Vector2i, color: int, amount: int, before: float, after: float) -> void:
	var corner: bool = game.board.is_corner(p)
	if color == PLAYER:
		_show_reaction("troubled" if corner or amount >= 3 else "")
		if before < Match.DRUNK_AT and after >= Match.DRUNK_AT:
			_say("drunk")
		elif before < Match.TIPSY_AT and after >= Match.TIPSY_AT:
			_say("tipsy")
		elif corner:
			_say("corner_player")
		else:
			_say("hurt" if amount >= 3 else "small")
	elif corner or amount >= 3:
		_show_reaction("happy")
		_say("corner_self" if corner else "good")


func _check_end() -> bool:
	if not game.is_over():
		return false
	var result := game.outcome()
	var score := tr("あなた %d － %s %d") % [game.board.count(PLAYER), tr(Opponent.NAME), game.board.count(CPU)]
	var won: bool = result.winner == PLAYER
	var knockout: bool = result.reason == "knockout"
	if knockout:
		_sound.play("knock")
	if knockout or result.reason in ["count", "sober"]:
		_play_later("win" if won else "lose", 0.6 if knockout else 0.0)
	match result.reason:
		"knockout":
			if won:
				_finish("knockout_self", tr("%sが酔いつぶれた！\nあなたの勝ち") % tr(Opponent.NAME), "passed_out")
			else:
				_finish("knockout_player", tr("あなたは酔いつぶれた…\n%sの勝ち") % tr(Opponent.NAME), "happy")
		"count", "sober":
			var sober: bool = result.reason == "sober"
			if sober:
				score += tr("\n同数、酔いが低い側の勝ち")
			if won:
				_finish("lose_sober" if sober else "lose", score + tr("\nあなたの勝ち"), "troubled")
			else:
				_finish("win_sober" if sober else "win", score + tr("\n%sの勝ち") % tr(Opponent.NAME), "happy")
		_:
			_finish("draw", score + tr("\n引き分け"), "normal")
	return true


func _finish(line: String, result: String, expression: String) -> void:
	state = State.OVER
	selected = ""
	cpu_plan = ""
	_view.set_markers([])
	_view.set_cursor(Vector2i(-1, -1))
	_preview.text = ""
	_show_reaction(expression, INF)
	_say(line)
	_status.text = "ゲーム終了"
	_update_hud()
	_title_button.visible = false
	if run == null:
		save.add_record({"single": {"size": game.board.size, "winner": game.outcome().winner,
				"reason": game.outcome().reason, "count": [game.board.count(PLAYER), game.board.count(CPU)],
				"drunk": [game.drunk[PLAYER], game.drunk[CPU]], "drank": [game.drank[PLAYER], game.drank[CPU]],
				"skills": game.skill_count[PLAYER]}})
		save.write()
		_show_dialog(result, [
			["6×6でもう一杯", new_game.bind(6)],
			["8×8でもう一杯", new_game.bind(8)],
			["タイトルへ", open_title],
		], 24, true)
		return
	var before: float = game.drunk[PLAYER]
	var level := run.level
	var cleared_stage := run.index
	var knocked: int = game.knocked_out()
	match run.finish_match(game):
		"won":
			save.run = {"phase": "reward", "run": run.to_dict(), "offers": run.reward_options()}
			save.write()
			var note := "" if before <= 0.0 else tr("\n酔いが一部残る　%d%% → %d%%") % [before, run.drunk]
			_show_dialog(result + note, [["ひと休み", show_break.bind(cleared_stage, knocked == CPU)]], 24, true)
		"draw":
			_save_start()
			_show_dialog(result + tr("\n「引き分け？ じゃあもう一回！」"),
					[["再戦", start_run_match], ["タイトルへ（自動保存）", open_title]], 22, true)
		"clear":
			var unlocked := save.unlock(level)
			_end_run(true)
			var final: bool = level == Run.MAX_LEVEL
			var note := tr("\nもっと遊びたい人向けに、酔度%dが選べるようになった") % save.unlocked if unlocked else ""
			var story: String = tr(Story.FINAL_ENDING if final else Story.ENDING)
			if knocked == CPU:
				story = tr(Story.WAKE) + "\n" + story
			_show_dialog(tr("%s\n%sクリア！%s") % [result, tr(Story.NIGHTS[level]), note],
					[["つづける", show_ending.bind(story, level)]], 22, true)
		"lost":
			_end_run(false)
			var story: String = tr(Story.LOSS_KNOCKOUT if knocked == PLAYER else Story.LOSS_COUNT)
			_show_dialog(tr("%s\n（%d杯目で終了）") % [result, run.index + 1],
					[["つづける", show_ending.bind(story)]], 22, true)


## ランを閉じて、リザルト用の記録を残す
func _end_run(cleared: bool) -> void:
	save.run = {}
	save.add_record({"run": run.to_dict(), "cleared": cleared})
	save.write()


## ランの結末の場面。cleared_level はクリアした酔度（負けたら -1）で、クリアならご褒美の絵を出す。
func show_ending(story: String, cleared_level := -1) -> void:
	_show_hud(false)
	var options := [["リザルトを見る", show_result]]
	if cleared_level < 0:
		_show_dialog(story, options, 22, true)
	else:
		_show_reward(Story.FINAL_PICTURE if cleared_level == Run.MAX_LEVEL else Story.CLEAR_PICTURE, story, options)


## 勝ったあとのひと休み。その杯のご褒美の絵を出す。ロゼは回復して、空いた瓶が増える。
func show_break(stage: int, woke: bool) -> void:
	_prepare(run.create_match())
	_show_hud(false)
	var text: String = tr(Story.picture_text(stage))
	if woke:
		text = tr(Story.WAKE) + "\n" + text
	_show_reward(stage, text, [["ご褒美を選ぶ", open_rewards]])


## 勝利後の強化。選択肢は保存してあるので、開き直しても変わらない。
func open_rewards() -> void:
	_prepare(run.create_match())
	_show_hud(false)
	var options := []
	for id in save.run.offers:
		var reward := run.describe(id)
		options.append(["%s\n%s" % [reward.name, reward.text], take_reward.bind(id)])
	options.append(["タイトルへ（自動保存）", open_title])
	_show_dialog(tr("ロゼからのご褒美を1つ\n%s") % _loadout(), options, 18, true)


func take_reward(id: String) -> void:
	run.apply_reward(id)
	_save_start()
	show_intro()


## low はロゼの顔が隠れないように画面の下側へ出す。
## options の要素は [文言, 呼び出し先]。それを並べた配列にすると横一列になる。
func _show_dialog(text: String, options: Array, font_size := 26, low := false) -> void:
	_dialog_area.position = Vector2(340, 310 if low else 160)
	_dialog_area.size = Vector2(600, 400 if low else 520)
	_dialog.custom_minimum_size = Vector2(540, 0)
	_dialog_label.text = text
	_dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_label.add_theme_font_size_override("font_size", font_size)
	for child in _dialog_box.get_children():
		_dialog_box.remove_child(child)
		child.queue_free()
	for option in options:
		var row: Control = _dialog_box
		var entries := [option]
		if option[0] is Array:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_dialog_box.add_child(row)
			entries = option
		for entry in entries:
			var button := _button(row, entry[0])
			button.add_theme_font_size_override("font_size", 17)
			button.custom_minimum_size = Vector2(0, 42)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# 押した処理がボタン自身を作り直すので、次のフレームで呼ぶ
			button.pressed.connect(entry[1], CONNECT_DEFERRED)
	_dialog.visible = true
	_dialog.reset_size()


## 直前に出したダイアログを、一枚絵に合わせて置き直す
func _place_dialog(area: Rect2, width: float) -> void:
	# 先にパネルを縮める。置き場所は中身より小さくできない。
	_dialog.custom_minimum_size = Vector2(width, 0)
	_dialog.reset_size()
	_dialog_area.position = area.position
	_dialog_area.size = area.size


func _expression() -> String:
	if _reaction != "" and _clock < _reaction_until:
		return _reaction
	if cpu_plan != "":
		return "scheme"
	if game.drunk[CPU] >= Match.DRUNK_AT:
		return "drunk"
	if game.drunk[CPU] >= Match.TIPSY_AT:
		return "tipsy"
	return "normal"


func _show_reaction(expression: String, seconds := 2.5) -> void:
	_reaction = expression
	_reaction_until = _clock + seconds


func _say(key: String) -> void:
	_speech.text = _opponent.line(key)
	_sound.play_voice(key)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds * pace).timeout


func _update_hud() -> void:
	for color in [PLAYER, CPU]:
		var drunk: float = game.drunk[color]
		var mood := tr("しらふ")
		if drunk >= Match.DRUNK_AT:
			mood = tr("べろべろ")
		elif drunk >= Match.TIPSY_AT:
			mood = tr("ほろ酔い")
		_bars[color].value = drunk
		_counts[color].text = tr("グラス %d　%s") % [game.board.count(color), mood]
	var foe: Array = game.owned[CPU].map(func(id): return tr(Match.SKILLS[id].name))
	_foe_skills.text = tr("使う技: %s") % (tr("・").join(foe) if foe else tr("なし"))
	var drunk: float = game.drunk[PLAYER]
	var coming := []
	for id in game.owned[PLAYER]:
		if drunk < Match.SKILLS[id].unlock:
			coming.append([Match.SKILLS[id].unlock, tr("%sが解禁") % tr(Match.SKILLS[id].name)])
	if drunk < game.hint_lost_at:
		coming.append([game.hint_lost_at, tr("ヒントが消える")])
	coming.sort_custom(func(a, b): return a[0] < b[0])
	_next_unlock.text = tr("ヒントが見えない！") if coming.is_empty() else tr("次: %d%%で%s") % coming[0]
	_plan_label.text = "" if cpu_plan == "" else tr("予告: 次の手で%s") % tr(Match.SKILLS[cpu_plan].name)
	_plan_label.visible = cpu_plan != ""
	for id in _skill_buttons:
		var skill: Dictionary = Match.SKILLS[id]
		var button: Button = _skill_buttons[id]
		button.visible = id in game.owned[PLAYER]
		var note: String = tr("使うと酔い+%d%%") % game.cost(PLAYER, id)
		if drunk < skill.unlock:
			note = tr("%d%%で解禁") % skill.unlock
		elif game.wait_of(PLAYER, id) > 0 and selected != id:
			note = tr("CT あと%dターン") % game.wait_of(PLAYER, id)
		elif drunk + game.cost(PLAYER, id) >= Match.DRUNK_MAX:
			note = tr("酔いつぶれるので不可")
		button.text = tr("%s%s　%s") % ["▶ " if selected == id else "", tr(skill.name), note]
		button.disabled = state != State.PLAYER_TURN or skill_used or not game.can_use(PLAYER, id)
		button.set_pressed_no_signal(selected == id)
	var cheese: int = run.cheese if run != null else 0
	var guard: int = game.guard[PLAYER]
	_item_button.visible = cheese > 0 or guard > 0
	_item_button.text = tr("チーズ効果中（残り%d回）") % guard if guard > 0 else tr("チーズを食べる（%d個）") % cheese
	_item_button.disabled = state != State.PLAYER_TURN or guard > 0
	_update_log()


func toggle_log() -> void:
	_log_open = not _log_open
	_log_panel.visible = _log_open
	_update_log()


func _update_log() -> void:
	_log_button.text = "プレイログを閉じる" if _log_open else "プレイログを見る"
	var lines: Array = game.history.map(_log_line)
	_log_text.text = tr("まだ何もありません") if lines.is_empty() else "\n".join(lines)


func _log_line(entry: Dictionary) -> String:
	var who := _name_of(entry.color)
	var foe := _name_of(Othello.opponent_of(entry.color))
	var head := "%d. " % entry.turn
	match entry.kind:
		"skill":
			return head + tr("%s %sを発動（自分の酔い +%d%%）") % [who, tr(Match.SKILLS[entry.id].name), roundi(entry.cost)]
		"move":
			var count: String = tr("%d枚返し") % entry.flipped
			if entry.glasses != entry.flipped:
				count += tr("（%d杯）") % entry.glasses
			return head + tr("%s %s　%s　%sの酔い +%d%%") % [who, BoardView.cell_name(entry.pos), count, foe, roundi(entry.gain)]
		"pour":
			return head + tr("%s %sを注ぎ替え　%sの酔い +%d%%") % [who, BoardView.cell_name(entry.pos), foe, roundi(entry.gain)]
		"pass":
			return head + tr("%sはパス") % who
		_:
			return head + tr("%sはチーズを食べた") % who


# --- UI ---

func _build_ui() -> void:
	var effect_layer := CanvasLayer.new()
	effect_layer.layer = 1
	add_child(effect_layer)
	var effect := ColorRect.new()
	_drunk_material.shader = preload("res://shaders/drunk.gdshader")
	effect.material = _drunk_material
	effect.set_anchors_preset(Control.PRESET_FULL_RECT)
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect_layer.add_child(effect)

	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Yu Gothic UI", "Meiryo", "Noto Sans CJK JP", "Hiragino Sans"])
	theme.default_font = font
	theme.default_font_size = 20
	root.theme = theme
	layer.add_child(root)

	_build_backdrop(root)
	_picture = Control.new()
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.clip_contents = true
	_picture.visible = false
	root.add_child(_picture)
	_picture_art = TextureRect.new()
	_picture_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.add_child(_picture_art)

	_log_panel = _panel(root, Vector2(940, 170), Vector2(320, 0))
	var log_box := VBoxContainer.new()
	_log_panel.add_child(log_box)
	_label(log_box, "プレイログ").add_theme_font_size_override("font_size", 16)
	_log_text = RichTextLabel.new()
	_log_text.custom_minimum_size = Vector2(290, 236)
	_log_text.scroll_following = true
	_log_text.add_theme_font_size_override("normal_font_size", 13)
	log_box.add_child(_log_text)
	_log_panel.visible = false

	var foe := _player_panel(root, CPU, "ロゼ（白ワイン）")
	foe.get_parent().position = Vector2(20, 16)
	_foe_skills = _label(foe, "")
	_foe_skills.add_theme_font_size_override("font_size", 14)

	_bubble = _panel(root, Vector2(920, 16), Vector2(340, 0))
	var box := VBoxContainer.new()
	_bubble.add_child(box)
	var speaker := _label(box, Opponent.NAME)
	speaker.add_theme_color_override("font_color", Color(1.0, 0.65, 0.7))
	_speech = _label(box, "")
	_speech.autowrap_mode = Locales.wrap_mode()
	_speech.custom_minimum_size = Vector2(310, 62)
	_plan_label = _label(box, "")
	_plan_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	_hud.append(_bubble)

	# 自分の状態と技は、左下にまとめる。中身が増えると上へ伸びる。
	var mine := _player_panel(root, PLAYER, "あなた（赤ワイン）")
	var panel: Control = mine.get_parent()
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 20
	panel.offset_right = 292
	panel.offset_top = -16
	panel.offset_bottom = -16
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_next_unlock = _label(mine, "")
	_next_unlock.add_theme_font_size_override("font_size", 14)
	_next_unlock.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	_build_skills(mine)

	var status_panel := _panel(root, Vector2.ZERO, Vector2(300, 0))
	status_panel.anchor_left = 1.0
	status_panel.anchor_right = 1.0
	status_panel.anchor_top = 1.0
	status_panel.anchor_bottom = 1.0
	status_panel.offset_left = -320
	status_panel.offset_right = -20
	status_panel.offset_top = -16
	status_panel.offset_bottom = -16
	status_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hud.append(status_panel)
	var status_box := VBoxContainer.new()
	status_panel.add_child(status_box)
	_progress = _label(status_box, "")
	_progress.add_theme_font_size_override("font_size", 15)
	_rule_label = _label(status_box, "")
	_rule_label.add_theme_font_size_override("font_size", 14)
	_status = _label(status_box, "")
	_status.autowrap_mode = Locales.wrap_mode()
	_status.custom_minimum_size = Vector2(270, 46)
	_status.add_theme_font_size_override("font_size", 17)
	_preview = _label(status_box, "")
	_preview.add_theme_font_size_override("font_size", 15)
	_preview.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	_preview.custom_minimum_size = Vector2(270, 22)
	_log_button = _button(status_box, "プレイログを見る")
	_log_button.add_theme_font_size_override("font_size", 14)
	_log_button.pressed.connect(toggle_log)
	_title_button = _button(status_box, "")
	_title_button.add_theme_font_size_override("font_size", 14)
	_title_button.pressed.connect(_on_title_pressed)

	_dialog_area = CenterContainer.new()
	_dialog_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_dialog_area)
	_dialog = _panel(_dialog_area, Vector2.ZERO, Vector2(540, 0))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	_dialog.add_child(content)
	_dialog_label = _label(content, "")
	_dialog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_box = VBoxContainer.new()
	_dialog_box.add_theme_constant_override("separation", 8)
	content.add_child(_dialog_box)

	_result = ResultView.new()
	_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result.visible = false
	root.add_child(_result)

	var cutin_layer := CanvasLayer.new()
	cutin_layer.layer = 3
	add_child(cutin_layer)
	_cutin = Cutin.new()
	_cutin.theme = theme
	cutin_layer.add_child(_cutin)


## 居酒屋の場面で部屋を隠す幕
func _build_backdrop(parent: Control) -> void:
	_backdrop = Control.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.visible = false
	parent.add_child(_backdrop)
	# 絵の縁が透けていても、後ろの部屋が見えないようにする
	var paper := ColorRect.new()
	paper.color = IZAKAYA_EDGE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(paper)
	var scene := TextureRect.new()
	scene.texture = Art.find("res://assets/izakaya/background")
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(scene)


## 名前・枚数・酔いのパネル。追加の行を入れる縦並びを返す。
func _player_panel(parent: Control, color: int, title: String) -> VBoxContainer:
	var panel := _panel(parent, Vector2.ZERO, Vector2(272, 0))
	_hud.append(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_titles[color] = _label(box, title)
	_titles[color].add_theme_font_size_override("font_size", 18)
	_counts[color] = _label(box, "")
	_counts[color].add_theme_font_size_override("font_size", 16)
	var bar := ProgressBar.new()
	bar.max_value = Match.DRUNK_MAX
	bar.custom_minimum_size = Vector2(240, 22)
	bar.add_theme_font_size_override("font_size", 13)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.75, 0.18, 0.3)
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.14)
	back.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", back)
	box.add_child(bar)
	_bars[color] = bar
	return box


func _panel(parent: Control, pos: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.03, 0.05, 0.85)
	style.border_color = Color(0.72, 0.55, 0.28)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = pos
	panel.custom_minimum_size = size
	parent.add_child(panel)
	return panel


func _label(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	parent.add_child(label)
	return label


func _build_skills(box: VBoxContainer) -> void:
	for id in Match.SKILLS:
		var button := _button(box, "")
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_color_override("font_pressed_color", Color(1.0, 0.8, 0.35))
		button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
		button.tooltip_text = Match.SKILLS[id].text
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(select_skill.bind(id))
		_skill_buttons[id] = button
		var text := _label(box, Match.SKILLS[id].text)
		text.add_theme_font_size_override("font_size", 12)
		text.modulate = Color(1, 1, 1, 0.75)
		button.visibility_changed.connect(func(): text.visible = button.visible)
	_item_button = _button(box, "")
	_item_button.add_theme_font_size_override("font_size", 15)
	_item_button.pressed.connect(use_cheese)


func _button(parent: Control, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_sound.play.bind("click"))
	parent.add_child(button)
	return button
