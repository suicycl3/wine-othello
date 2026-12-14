## ルールの確認と、ゲームの自動プレイ
## godot --headless --path . -s tests/run_tests.gd
extends SceneTree

const Othello := preload("res://scripts/othello.gd")
const Match := preload("res://scripts/match.gd")
const AI := preload("res://scripts/ai.gd")
const Run := preload("res://scripts/run.gd")
const SaveData := preload("res://scripts/save_data.gd")
const Story := preload("res://scripts/story.gd")
const Art := preload("res://scripts/art.gd")
const Locales := preload("res://scripts/locales.gd")

const TEST_SAVE := "user://test_save.cfg"

var _failures := 0


func _initialize() -> void:
	# 実行環境の言語に左右されないよう、原文（日本語）で動かす
	Locales.auto_detect = false
	_run()


func _check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	for size in [6, 8]:
		var b = Othello.new(size)
		_check(b.count(1) == 2 and b.count(2) == 2 and b.legal_moves(1).size() == 4,
				"%d×%d の初期配置と初手" % [size, size])
		_check(b.play(Vector2i(0, 0), 1).is_empty(), "不正な手は無視")

	var m = Match.new(6)
	var p: Vector2i = m.board.legal_moves(1)[0]
	m.move(p, 1)
	_check(is_equal_approx(m.drunk[2], m.per_glass) and m.drunk[1] == 0.0, "裏返された側だけが飲む")

	m = Match.new(6)
	_check(not m.can_use(1, "toast"), "30%未満では乾杯できない")
	m.drunk[1] = 30.0
	_check(m.can_use(1, "toast") and not m.can_use(1, "bottomless"), "30%で乾杯だけ解禁")
	m.move(m.board.legal_moves(1)[0], 1, true)
	_check(is_equal_approx(m.drunk[2], m.per_glass * 2) and is_equal_approx(m.drunk[1], 33.0),
			"乾杯は相手が2倍飲み、自分は+3%")
	m.drunk[1] = 97.0
	_check(not m.can_use(1, "toast"), "代償で100%に届く技は使えない")

	m = Match.new(6)
	m.drunk[1] = 40.0
	_check(not AI.wants(m, 1, "toast"), "1枚しか裏返らないときは乾杯しない")
	m.drunk[2] = 98.0
	_check(AI.wants(m, 1, "toast"), "酔いつぶせるなら乾杯する")

	m = Match.new(6)
	m.drunk[1] = 70.0
	m.board.set_cell(Vector2i(0, 0), 2)
	var targets: Array = m.pour_targets(1)
	_check(not targets.is_empty() and not Vector2i(0, 0) in targets, "注ぎ替えは角を選べない")
	var reds: int = m.board.count(1)
	var before: float = m.drunk[2]
	_check(m.pour(targets[0], 1) and m.board.count(1) == reds + 1
			and is_equal_approx(m.drunk[2], before + m.per_glass) and is_equal_approx(m.drunk[1], 82.0),
			"注ぎ替えは1杯を自分の色にし、相手が飲む")

	m = Match.new(6)
	m.drunk[1] = 40.0
	m.drunk[2] = 20.0
	_check(m.outcome() == {"winner": 2, "reason": "sober"}, "同数なら酔いが低い側の勝ち")
	m.drunk[2] = 100.0
	_check(m.outcome() == {"winner": 1, "reason": "knockout"}, "100%は酔いつぶれ負け")

	_test_run()
	_test_levels()
	_test_cooldown()

	var main = load("res://scenes/main.tscn").instantiate()
	DirAccess.remove_absolute(TEST_SAVE)
	main.save_path = TEST_SAVE
	root.add_child(main)
	await process_frame
	main.pace = 0.01
	_check("お酒は楽しく" in main._dialog_label.text and _button_texts(main._dialog) == ["わかった！　はじめる"],
			"起動すると最初に注意書きが出る")
	main._dialog_box.get_child(0).pressed.emit()
	await process_frame
	await process_frame
	_check("ワインオセロ" in main._dialog_label.text, "注意書きを閉じるとタイトルになる")
	var firsts := []
	var used := {}
	for g in 6:
		main.new_game(6 if g < 4 else 8)
		firsts.append(main.next_first)
		var guard := 0
		while main.state != main.State.OVER and guard < 60000:
			if main.state == main.State.PLAYER_TURN:
				if not main.skill_used and main.selected == "":
					for id in ["pour", "bottomless", "toast"]:
						if main.game.can_use(1, id) and randf() < 0.5:
							main.select_skill(id)
							used[id] = true
							break
				if main.selected == "pour":
					main.try_player_move(AI.choose_pour(main.game, 1))
				else:
					main.try_player_move(AI.choose(main.game, 1, main.selected == "toast", 2))
			await process_frame
			guard += 1
		_check(main.state == main.State.OVER, "%d局目(%d×%d)が終局する 赤%d 白%d 酔い %.0f / %.0f %s" % [
				g + 1, main.board_size, main.board_size, main.game.board.count(1), main.game.board.count(2),
				main.game.drunk[1], main.game.drunk[2], main.game.outcome().reason])
	_check(firsts[0] != firsts[1] and firsts[0] == firsts[2], "先手が対局ごとに交代する")
	print("プレイヤーが使った技: ", used.keys())
	main.new_game(6)
	_check(main.game.drunk[1] == 0.0 and main.game.board.count(1) <= 4, "再戦でリセットされる")
	await _test_run_screens(main)
	await _test_rules(main)
	await _test_save(main)
	await _test_cutin(main)
	await _test_wine(main)
	await _test_log(main)
	_test_sound(main)
	_test_language(main)
	await _test_pictures(main)
	DirAccess.remove_absolute(TEST_SAVE)
	main.queue_free()
	await process_frame
	print("failures: %d" % _failures)
	quit(1 if _failures else 0)


## 技は使ったあと CT のぶん、自分の手番では使えない
func _test_cooldown() -> void:
	var m = Match.new(6)
	m.drunk[1] = 40.0
	m.pay(1, "toast")
	m.end_turn(1)
	var waited := 0
	while not m.can_use(1, "toast") and waited < 10:
		m.end_turn(2)
		m.end_turn(1)
		waited += 1
	_check(waited == Match.SKILLS.toast.ct and m.wait_of(2, "toast") == 0, "乾杯は使ったあと%dターン使えない" % Match.SKILLS.toast.ct)
	m.pay(1, "toast")
	var copy = Match.from_dict(m.to_dict())
	_check(copy.wait_of(1, "toast") == m.wait_of(1, "toast") and copy.history.size() == m.history.size(),
			"CT とプレイログは中断しても残る")
	_check(AI.plan_skill(copy, 1) == "", "CT 中の技は予告しない")


## あなたのワインの色。見た目だけを入れ替える。
func _test_wine(main) -> void:
	var expected := {"red": [false, false], "white": [true, true], "alternate": [false, true]}
	for wine in expected:
		main.set_wine(wine)
		main.save.last_white = true
		var got := []
		for i in 2:
			main.new_game(6)
			got.append(main.player_white)
			await _wait_player(main)
		_check(got == expected[wine], "ワインの色: %s" % wine)
	main.set_wine("white")
	main.new_game(6)
	await _wait_player(main)
	_check(main._titles[1].text == "あなた（白ワイン）" and main._view.swapped
			and main._view._pieces.values().all(func(piece): return piece.swapped), "白を選ぶとグラスとパネルが白になる")
	_check(SaveData.new(TEST_SAVE).wine == "white", "ワインの色が保存される")
	main.set_wine("red")


func _test_log(main) -> void:
	main.new_game(6)
	await _wait_player(main)
	main.game.drunk[1] = 40.0
	main.set_cutin("off")
	main.select_skill("toast")
	var p: Vector2i = main.game.board.legal_moves(1)[0]
	main.try_player_move(p)
	await _wait_player(main)
	main.toggle_log()
	# ロゼが先手の対局もあるので、自分の手だけを見る
	var kinds: Array = main.game.history.filter(func(e): return e.color == 1).map(func(e): return e.kind)
	_check(kinds == ["skill", "move"] and main._log_panel.visible
			and "乾杯を発動" in main._log_text.text and main._view.cell_name(p) in main._log_text.text,
			"プレイログに技と打った場所が出る")
	_check(main.game.history[-1].color == 2 and main.game.wait_of(1, "toast") > 0, "ロゼの手も残り、CT が始まる")
	main.toggle_log()
	_check(not main._log_panel.visible, "プレイログは閉じられる")
	main.set_cutin("full")
	main.open_title()


func _test_run() -> void:
	var run := Run.new()
	var m := run.create_match()
	_check(m.owned[1] == ["toast"] and m.owned[2].is_empty() and m.board.size == 6, "第1戦は6×6、技は自分の乾杯だけ")
	m.drunk[1] = 80.0
	_check(not m.can_use(1, "bottomless"), "覚えていない技は使えない")
	m.drunk[2] = 100.0
	_check(run.finish_match(m) == "won" and run.index == 1 and is_equal_approx(run.drunk, 80.0 * Run.CARRY),
			"勝つと酔いの一部が残る")
	_check(run.first_player() == 2, "第2戦は相手が先手")
	var offers := run.reward_options()
	_check(offers.size() == 3 and offers.all(func(id): return run.describe(id).name != ""), "強化は3択")
	run.drunk = 40.0
	run.apply_reward("water")
	_check(is_equal_approx(run.drunk, 10.0), "水で酔いが30%下がる")
	run.apply_reward("learn:pour")
	run.apply_reward("light:toast")
	run.apply_reward("liver")
	m = run.create_match()
	_check("pour" in m.owned[1] and m.cost(1, "toast") == 1.0 and m.cost(2, "toast") == 3.0,
			"覚えた技と軽くした代償は自分だけに効く")
	_check(is_equal_approx(m.intake(1, 10), 10 * m.per_glass * 0.9), "強い肝臓で飲む量が1割減る")
	m.guard[1] = 1
	var full := m.intake(1, 1) * 2.0
	var flips := m.move(m.board.legal_moves(2)[0], 2).size()
	_check(is_equal_approx(m.drunk[1], 10.0 + full * flips * 0.5) and m.guard[1] == 0,
			"チーズは飲む量を半分にして回数が減る")
	m.drunk[1] = 100.0
	_check(run.finish_match(m) == "lost", "負けるとランは終わる")
	run.index = 5
	m = run.create_match()
	m.drunk[2] = 100.0
	_check(run.finish_match(m) == "clear" and m.board.size == 8, "第6戦に勝つとクリア")


func _button_texts(node: Node) -> Array:
	var result := []
	for child in node.get_children():
		if child is Button:
			result.append(child.text)
		result.append_array(_button_texts(child))
	return result


## 遊び方はページを送って読める
func _test_rules(main) -> void:
	var last: int = main.RULES.size() - 1
	main.show_rules()
	await process_frame
	_check(_button_texts(main._dialog) == ["次へ", "タイトルへ"], "遊び方の最初のページ")
	main.show_rules(last)
	await process_frame
	_check(_button_texts(main._dialog) == ["前へ", "タイトルへ"], "遊び方の最後のページ")
	_check(main.RULES.all(func(r): return r.text.get_slice_count("\n") <= main.RULES_LINES), "遊び方の各ページが行数に収まる")
	main.open_title()
	_check(main._dialog_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "遊び方を閉じると中央寄せに戻る")


## ランの画面遷移を、勝敗を指定して最後まで通す
func _test_run_screens(main) -> void:
	main.start_run()
	var pages: int = Story.PROLOGUES[main.run.level].size()
	for i in pages + 1:
		await process_frame
		main._dialog_box.get_child(0).pressed.emit()
		await process_frame
	_check(not main._dialog.visible, "導入と一杯目の場面を送ると対局が始まる")
	var results := 0
	for i in 6:
		if i > 0:
			_check(Story.STAGES[i].title in main._dialog_label.text, "%d杯目の場面が出る" % (i + 1))
			main.start_run_match()
		await process_frame
		_check(not main._picture.visible, "対局中は一枚絵を出さない")
		_check(main.game.board.size == main.run.stage().size, "ラン第%d戦の開始" % (i + 1))
		main.run.cheese = 1
		var guard := 0
		while main.state != main.State.PLAYER_TURN and guard < 5000:
			await process_frame
			guard += 1
		main.use_cheese()
		_check(main.game.guard[1] == Run.CHEESE_TIMES and main.run.cheese == 0, "チーズを食べられる")
		main.game.drunk[2] = 100.0
		main._generation += 1
		main._check_end()
		if i < 5:
			main.show_break(i, true)
			_check(Story.BREAKS[i] in main._dialog_label.text and main.save.seen_pictures().has(i),
					"%d杯目に勝つと場面が出て思い出に残る" % (i + 1))
			_check(main._picture.visible == (Art.find("res://assets/reward/" + Story.PICTURES[i].file) != null),
					"%d杯目のご褒美の絵が出る" % (i + 1))
			main.open_rewards()
			await process_frame
			_check(main._dialog_box.get_child_count() == 4, "3択とタイトルへのボタンが表示される")
			main._dialog_box.get_child(0).pressed.emit()
			await process_frame
			results += 1
	_check(results == 5 and "クリア" in main._dialog_label.text, "6戦を通してクリア画面になる")
	_check(main.save.unlocked == 1 and main.save.level == 0 and main.save.run.is_empty(),
			"クリアすると酔度1が解放され（選択は変えない）、中断データは消える")
	_check(main.save.last.cleared and main.save.last.run.history.size() == 6, "クリアした記録が残る")
	main.show_result()
	await process_frame
	_check(main._result.visible and not main._bubble.visible, "リザルトが出て、対局の表示は隠れる")
	_check("もう一度、六杯勝負" in _button_texts(main._result), "終わった直後のリザルトからは再挑戦できる")
	main.open_title()
	_check(main.run == null and main._dialog.visible and not main._result.visible, "タイトルへ戻れる")
	_check(main._hud.all(func(c): return not c.visible), "タイトルでは対局の表示を出さない")


func _test_levels() -> void:
	var base := Run.new()
	var hard := Run.new()
	hard.level = Run.MAX_LEVEL
	_check(hard.ai_depth() == base.ai_depth() + 1 and hard.ai_clumsy() == base.ai_clumsy() * 0.5, "酔度1: 相手が賢くなる")
	_check(base.carry() == 0.25 and hard.carry() == 0.4, "酔度2: 持ち越しが増える")
	_check(base.opponent_skills().is_empty() and hard.opponent_skills() == ["toast"], "酔度3: 相手の技が増える")
	_check(base.reward_options().size() == 3 and hard.reward_options().size() == 2, "酔度4: 2択")
	_check(is_equal_approx(hard.create_match().intake(1, 10), base.create_match().intake(1, 10) * 1.2)
			and is_equal_approx(hard.create_match().intake(2, 10), base.create_match().intake(2, 10)),
			"酔度5: 自分だけ飲まされる量が2割増し")
	DirAccess.remove_absolute(TEST_SAVE)
	var save := SaveData.new(TEST_SAVE)
	_check(save.unlock(0) and save.unlocked == 1 and not save.unlock(0), "解放は1段階ずつ")
	save.write()
	_check(SaveData.new(TEST_SAVE).unlocked == 1, "解放状況が保存される")
	save.unlock(Run.MAX_LEVEL)
	_check(save.unlocked == Run.MAX_LEVEL, "酔度は5が上限")
	DirAccess.remove_absolute(TEST_SAVE)


func _wait_player(main) -> void:
	var guard := 0
	while main.state != main.State.PLAYER_TURN and guard < 5000:
		await process_frame
		guard += 1


## 中断して、保存ファイルから読み直して再開する
func _reload(main) -> void:
	main.open_title()
	main.save = SaveData.new(TEST_SAVE)
	main.continue_run()
	await _wait_player(main)


func _test_save(main) -> void:
	main.start_run()
	main.start_run_match()
	await _wait_player(main)
	main.run.cheese = 2
	main.use_cheese()
	main.try_player_move(main.game.board.legal_moves(1)[0])
	await process_frame
	await _wait_player(main)
	var cells: PackedByteArray = main.game.board.cells.duplicate()
	var drunk: Dictionary = main.game.drunk.duplicate()
	var guard: int = main.game.guard[1]
	await _reload(main)
	_check(main.game.board.cells == cells and main.game.drunk == drunk, "対局の途中から再開できる")
	_check(main.run.cheese == 1 and main.game.guard[1] == guard, "チーズの残りも保たれる")

	main.game.drunk[1] = 80.0
	main.game.drunk[2] = 100.0
	main._generation += 1
	main._check_end()
	var offers: Array = main.save.run.offers.duplicate()
	main.open_title()
	main.save = SaveData.new(TEST_SAVE)
	main.continue_run()
	await process_frame
	_check(main.run.index == 1 and main.save.run.offers == offers and main._dialog.visible,
			"強化の選択中に中断しても選択肢が変わらない")
	main.take_reward(offers[0])
	_check(main.save.run.phase == "start", "ご褒美のあとは次の場面から再開できる")
	main.start_run_match()
	await _wait_player(main)
	_check(main.save.run.phase == "turn" and main.save.run.run.index == 1, "次の対局が保存される")

	main.game.drunk[1] = 100.0
	main._generation += 1
	main._check_end()
	_check(SaveData.new(TEST_SAVE).run.is_empty(), "負けたランは続きから始められない")
	var last: Dictionary = SaveData.new(TEST_SAVE).last
	_check(not last.cleared and last.run.history.size() == 2 and last.run.rewards.size() == 1,
			"負けたランもリザルトに残る")
	main.show_result()
	await process_frame
	_check(main._result.visible, "前回のリザルトを開き直せる")
	var count: int = main.save.records.size()
	main.new_game(6)
	await _wait_player(main)
	main.game.drunk[2] = 100.0
	main._generation += 1
	main._check_end()
	var reloaded := SaveData.new(TEST_SAVE)
	_check(reloaded.records.size() == count + 1 and reloaded.records[-1].single.winner == 1
			and reloaded.last.run.history.size() == 2, "単発も含めて履歴がすべて残る")
	_check(reloaded.records.filter(func(r): return r.has("run")).size() >= 2, "前のランも消えない")
	main.show_history(0)
	await process_frame
	_check("対戦履歴" in main._dialog_label.text and main._dialog_box.get_child_count() >= 3, "履歴の一覧が出る")
	main._dialog_box.get_child(0).pressed.emit()
	await process_frame
	_check("単発" in main._dialog_label.text, "新しい順で、単発の詳細を開ける")
	main.show_record(main.save.last_run_index(), 0)
	await process_frame
	_check(main._result.visible, "履歴から過去のランのリザルトを開ける")
	_check(_button_texts(main._result) == ["対戦履歴へ戻る", "タイトルへ"], "履歴の詳細からは対戦を始められない")
	main.open_title()
	var old := ConfigFile.new()
	old.set_value("result", "data", {"run": {}, "cleared": true})
	old.save("user://old_save.cfg")
	_check(SaveData.new("user://old_save.cfg").records.size() == 1, "以前の保存の直近の結果を引き継ぐ")
	DirAccess.remove_absolute("user://old_save.cfg")
	main.open_title()


## タイトルの絵の切り替えと、ご褒美の絵の見返し
func _test_pictures(main) -> void:
	DirAccess.remove_absolute(TEST_SAVE)
	main.save = SaveData.new(TEST_SAVE)
	_check(main.save.title_key() == "new" and main.save.cleared_nights().is_empty(), "未クリアのタイトル")
	main.save.run = {"phase": "start", "run": {"level": 0, "index": 2}}
	_check(main.save.title_key() == "run_early", "中断中の三杯目までのタイトル")
	main.save.run.run.index = 3
	_check(main.save.title_key() == "run_late", "中断中の四杯目からのタイトル")
	main.save.run = {}
	main.save.add_record({"run": {"level": 0, "index": 5}, "cleared": true})
	_check(main.save.title_key() == "some" and main.save.cleared_nights() == [0], "一夜クリア後のタイトル")
	main.save.unlocked = Run.MAX_LEVEL
	_check(main.save.title_key() == "some", "最後の夜は解放だけではクリア扱いにしない")
	main.save.add_record({"run": {"level": Run.MAX_LEVEL, "index": 5}, "cleared": true})
	_check(main.save.title_key() == "all" and main.save.cleared_nights().size() == 6, "六夜クリア後のタイトル")
	for key in ["new", "run_early", "run_late", "some", "all"]:
		_check(load("res://scripts/art.gd").find("res://assets/title/" + key) != null, "タイトルの絵がある: " + key)
	main.open_title()
	_check(main._picture.visible, "タイトルに絵が出る")
	main.show_memories()
	await process_frame
	var count: int = Story.PICTURES.size()
	_check("%d / %d" % [count, count] in main._dialog_label.text and main._dialog_box.get_child_count() == count + 1,
			"思い出に六杯と最後の結末が並ぶ")
	for index in count:
		main.show_memory(index)
		var found: bool = Art.find("res://assets/reward/" + Story.PICTURES[index].file) != null
		_check(main._picture.visible == found and Story.PICTURES[index].title in main._dialog_label.text,
				"ご褒美の絵を見返せる: %s%s" % [Story.PICTURES[index].title, "" if found else "（絵はまだない）"])
	main.show_ending(Story.ENDING, 0)
	_check(main._picture.visible, "クリアの結末にご褒美の絵が出る")
	main.save = SaveData.new("user://no_save.cfg")
	main.save.run = {"phase": "reward", "run": {"history": [{"index": 0, "winner": 1}, {"index": 1, "winner": 0}]}}
	_check(main.save.seen_pictures() == [0], "中断中のランも、勝った杯だけ思い出に入る")
	main.save = SaveData.new(TEST_SAVE)
	main.show_ending(Story.LOSS_COUNT)
	main.new_game(6)
	_check(not main._picture.visible, "対局中は一枚絵を出さない")
	await process_frame
	main.open_title()


func _nodes_of(node: Node, type: String) -> Array:
	var result := []
	for child in node.get_children():
		if child.is_class(type):
			result.append(child)
		result.append_array(_nodes_of(child, type))
	return result


## 文字を作り直せる言語の切り替え。訳は locale/<コード>.po。
func _test_language(main) -> void:
	_check(Locales.detect() == "ja" and TranslationServer.get_locale().begins_with("ja"), "テストは日本語で動く")
	main.show_settings()
	var names := _button_texts(main._dialog)
	_check(Locales.LIST.all(func(e): return e.name in names), "設定に言語ごとのボタンが並ぶ")
	main.set_language("en")
	_check(TranslationServer.get_locale().begins_with("en") and main.save.language == "en", "言語を英語にできる")
	_check(tr("設定") == "Settings" and "Back" in _button_texts(main._dialog).map(func(t): return tr(t)), "設定の文字が英語になり、開き直される")
	_check(main._name_of(1) == "You" and main._name_of(2) == "Rose", "名前が英語になる")
	_check(SaveData.new(TEST_SAVE).language == "en", "言語が保存される")
	main.show_credits()
	_check(main._dialog_label.text.begins_with("Credits"), "クレジットの見出しも英語になる")
	main.new_game(6)
	var shot: String = main._counts[1].text
	_check(shot.begins_with("Glasses "), "対局画面の文字（グラス数）が英語になる")
	main.show_settings()
	main.set_language("ja")
	_check(tr("設定") == "設定" and main.save.language == "ja", "日本語に戻せる")
	Locales.apply("xx")
	_check(TranslationServer.get_locale().begins_with("ja"), "対応していない言語は原文（日本語）にする")
	_test_translation_coverage()


## コードにある日本語の文字列が、すべて英語に訳されているか（訳し忘れの検出）。
func _test_translation_coverage() -> void:
	var english: Translation = load("res://locale/en.po")
	# 訳さなくてよいもの: 言語名、二言語の見出し、ログ
	var skip := ["日本語", "言語 / Language", "保存できませんでした: %s (%d)"]
	var pattern := RegEx.new()
	pattern.compile("\"\"\"([\\s\\S]*?)\"\"\"|\"((?:[^\"\\\\\n]|\\\\.)*)\"")
	var japanese := RegEx.new()
	japanese.compile("[\u3040-\u30ff\u4e00-\u9fff\uff00-\uffef\u3000-\u303f]")
	var specifier := RegEx.new()
	specifier.compile("%[sd]")
	var missing := []
	var mismatch := []
	var checked := 0
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"):
			continue
		var lines := []
		for line in FileAccess.get_file_as_string("res://scripts/" + file).split("\n"):
			if not line.strip_edges().begins_with("#"):
				lines.append(line)
		for found in pattern.search_all("\n".join(lines)):
			var text: String = found.get_string(1) if found.get_string(1) != "" else found.get_string(2).c_unescape()
			if japanese.search(text) == null or text in skip:
				continue
			checked += 1
			var message := english.get_message(text)
			if message == "":
				missing.append("%s: %s" % [file, text.substr(0, 30)])
			elif specifier.search_all(text).size() != specifier.search_all(message).size():
				mismatch.append("%s: %s" % [file, text.substr(0, 30)])
	print("訳を確かめた文字列: %d" % checked)
	if not missing.is_empty():
		print("訳がない: ", missing)
	if not mismatch.is_empty():
		print("書式（%s %d）の数が違う: ", mismatch)
	_check(checked > 250 and missing.is_empty(), "コードの日本語の文字列がすべて英語に訳されている")
	_check(mismatch.is_empty(), "訳の書式（%s %d）の数が原文と同じ")


## 音は BGM・SE・ボイスに分かれ、音量とミュートを設定で変えられる。音源がなければ無音。
func _test_sound(main) -> void:
	const Sound := preload("res://scripts/sound.gd")
	const Credits := preload("res://scripts/credits.gd")
	var sound = main._sound
	var one: Dictionary = main.flip_style(1)
	var many: Dictionary = main.flip_style(main.FLIP_FULL)
	var more: Dictionary = main.flip_style(30)
	_check(is_equal_approx(one.step, 0.07) and is_equal_approx(one.gain, 0.0), "裏返しが1枚なら基準の音程と音量")
	_check(is_equal_approx(many.step, 0.10) and is_equal_approx(many.gain, 4.0) and more == many,
			"裏返しが多いと音程の上がり幅と音量が増え、上限で止まる")
	_check(main.flip_style(5).gain > 0.0 and main.flip_style(5).gain < many.gain, "枚数の途中は間の値")
	_check(Sound.stream_of("se", "no_such_sound") == null, "音源がない音は無音")
	for player in sound._se_players:
		player.stop()
	sound.play("no_such_sound")
	sound.play_voice("no_such_voice")
	sound.play_bgm("no_such_bgm")
	_check(not sound._se_players.any(func(p): return p.playing) and not sound._voice.playing
			and not sound._bgm.playing, "音源がなければ何も鳴らさない")
	# 音源を差し込むと、種類ごとのバスで鳴る
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(16000)
	clip.data = data
	for kind in ["se", "voice", "bgm"]:
		Sound.set_stream(kind, "test", clip)
	sound.play("test")
	sound.play_voice("test")
	sound.play_bgm("test")
	_check(sound._se_players.any(func(p): return p.playing and p.bus == "SE") and sound._voice.playing
			and sound._voice.bus == "Voice" and sound._bgm.playing and sound._bgm.bus == "BGM",
			"SE・ボイス・BGM はそれぞれのバスで鳴る")
	sound.stop_bgm()
	# 設定画面の音量
	main.show_settings()
	var sliders := _nodes_of(main._dialog_box, "HSlider")
	var mutes := _nodes_of(main._dialog_box, "Button").filter(func(b): return b.toggle_mode and b.text.begins_with("ミュート"))
	_check(sliders.size() == 3 and mutes.size() == 3, "設定にBGM・SE・ボイスの音量とミュートが並ぶ")
	sliders[1].value = 50.0
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SE")), linear_to_db(0.5))
			and is_equal_approx(SaveData.new(TEST_SAVE).volume.se, 0.5), "SE の音量が変わって保存される")
	mutes[0].button_pressed = true
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("BGM")) and SaveData.new(TEST_SAVE).muted.bgm
			and not AudioServer.is_bus_mute(AudioServer.get_bus_index("SE")), "BGM だけミュートされて保存される")
	main.show_settings()
	_check(_nodes_of(main._dialog_box, "HSlider")[1].value == 50.0
			and _nodes_of(main._dialog_box, "Button").filter(func(b): return b.toggle_mode)[0].button_pressed,
			"設定を開き直しても音量とミュートが残っている")
	main.set_volume(100.0, "se")
	main.set_muted(false, "bgm")
	# クレジットは、載せる素材があるときだけタイトルに出る
	main.open_title()
	_check(("クレジット" in _button_texts(main._dialog)) == not Credits.ENTRIES.is_empty(),
			"クレジットのボタンは載せる素材があるときだけ出る")
	if not Credits.ENTRIES.is_empty():
		main.show_credits()
		_check(Credits.ENTRIES.all(func(e): return e.name in main._dialog_label.text and e.url in main._dialog_label.text),
				"クレジットに名称とリンクが出る")
		main.open_title()

func _test_cutin(main) -> void:
	const Cutin := preload("res://scripts/cutin.gd")
	_check(Cutin.stage_of(0.0) == 0 and Cutin.stage_of(35.0) == 1 and Cutin.stage_of(65.0) == 2,
			"カットインはロゼの酔いで3段階")
	main.save.cutin = "full"
	main.pace = 1.0
	for id in ["toast", "bottomless", "pour"]:
		main.new_game(6)
		await _wait_player(main)
		main.game.drunk[1] = 75.0
		main.game.drunk[2] = 70.0
		main.select_skill(id)
		var cells: PackedByteArray = main.game.board.cells.duplicate()
		if id == "pour":
			main.try_player_move(main.game.pour_targets(1)[0])
		else:
			main.try_player_move(main.game.board.legal_moves(1)[0])
		_check(main._cutin.visible and main._cutin.skill == id and main._cutin.stage == 2
				and main.game.board.cells == cells, "%sはカットインのあとに効果が出る" % id)
		await create_timer(2.3).timeout
		_check(not main._cutin.visible and main.game.board.cells != cells, "%sのカットインが終わると進む" % id)
	main.new_game(6)
	await _wait_player(main)
	main.game.drunk[1] = 40.0
	main.select_skill("toast")
	main.try_player_move(main.game.board.legal_moves(1)[0])
	main.open_title()
	_check(not main._cutin.visible, "タイトルへ戻るとカットインも消える")
	# クリックで飛ばすと、すぐ先へ進む
	main.new_game(6)
	await _wait_player(main)
	main.game.drunk[1] = 40.0
	main.select_skill("toast")
	main.try_player_move(main.game.board.legal_moves(1)[0])
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	main._cutin._gui_input(click)
	_check(not main._cutin.visible, "クリックでカットインを飛ばせる")
	main.open_title()
	main.set_cutin("off")
	_check(SaveData.new(TEST_SAVE).cutin == "off", "カットインの設定が保存される")
	var old := ConfigFile.new()
	old.set_value("settings", "cutin", false)
	old.save("user://old_cutin.cfg")
	_check(SaveData.new("user://old_cutin.cfg").cutin == "off", "以前の「なし」の保存を引き継ぐ")
	DirAccess.remove_absolute("user://old_cutin.cfg")
	main.new_game(6)
	await _wait_player(main)
	main.game.drunk[1] = 40.0
	main.select_skill("toast")
	main.try_player_move(main.game.board.legal_moves(1)[0])
	_check(not main._cutin.visible, "設定で切るとカットインは出ない")
	main.open_title()
