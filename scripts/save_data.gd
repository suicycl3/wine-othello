## 解放した難易度と、中断中のランの保存
extends RefCounted

const Run := preload("res://scripts/run.gd")
const Match := preload("res://scripts/match.gd")
const Story := preload("res://scripts/story.gd")

const CUTINS := ["full", "short", "off"]
const WINES := ["red", "white", "random", "alternate"]

var path: String
## 選べる酔度の上限
var unlocked := 0
## 次のランで使う酔度
var level := 0
## 中断中のラン。なければ空。phase は "turn" / "start" / "reward"。
var run := {}
## 終わった対戦の記録（古い順、すべて残す）。
## 六杯勝負は {"date", "run", "cleared"}、単発は {"date", "single"}。
var records: Array = []
## 最後に終わったランの記録。なければ空。
var last: Dictionary:
	get:
		var index := last_run_index()
		return records[index] if index >= 0 else {}
## 設定: 技のカットインの出し方（CUTINS のどれか）
var cutin := "full"
## 設定: あなたのワインの色（WINES のどれか）
var wine := "red"
## 色を交互にするとき、前の対局が白だったか。最初は赤から始める
var last_white := true
## 設定: 言語のコード（Locales.LIST）。空なら実行環境の言語から決める
var language := ""
## 設定: 音量（0〜1）とミュート。キーは BGM・SE・ボイス
var volume := {"bgm": 1.0, "se": 1.0, "voice": 1.0}
var muted := {"bgm": false, "se": false, "voice": false}


func _init(file := "user://save.cfg") -> void:
	path = file
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	unlocked = clampi(config.get_value("progress", "unlocked", 0), 0, Run.MAX_LEVEL)
	level = clampi(config.get_value("progress", "level", 0), 0, unlocked)
	run = config.get_value("run", "data", {})
	records = config.get_value("history", "records", [])
	# 直近のランだけを残していた頃の保存を引き継ぐ
	var old: Dictionary = config.get_value("result", "data", {})
	if records.is_empty() and not old.is_empty():
		records = [old]
	# 前の保存は「あり/なし」の真偽値
	var saved_cutin = config.get_value("settings", "cutin", "full")
	if saved_cutin is bool:
		saved_cutin = "full" if saved_cutin else "off"
	cutin = saved_cutin if saved_cutin in CUTINS else "full"
	wine = config.get_value("settings", "wine", "red")
	if not wine in WINES:
		wine = "red"
	last_white = config.get_value("settings", "last_white", true)
	language = config.get_value("settings", "language", "")
	for kind in volume:
		volume[kind] = clampf(config.get_value("audio", "volume_" + kind, 1.0), 0.0, 1.0)
		muted[kind] = config.get_value("audio", "mute_" + kind, false)


func write() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "unlocked", unlocked)
	config.set_value("progress", "level", level)
	config.set_value("run", "data", run)
	config.set_value("history", "records", records)
	config.set_value("settings", "cutin", cutin)
	config.set_value("settings", "wine", wine)
	config.set_value("settings", "last_white", last_white)
	config.set_value("settings", "language", language)
	for kind in volume:
		config.set_value("audio", "volume_" + kind, volume[kind])
		config.set_value("audio", "mute_" + kind, muted[kind])
	var error := config.save(path)
	if error != OK:
		push_error("保存できませんでした: %s (%d)" % [path, error])


func add_record(entry: Dictionary) -> void:
	entry["date"] = Time.get_datetime_string_from_system(false, true).left(16)
	records.append(entry)


func last_run_index() -> int:
	for i in range(records.size() - 1, -1, -1):
		if records[i].has("run"):
			return i
	return -1


## 見たことのあるご褒美の絵（Story.PICTURES の添字、小さい順）。勝った杯の記録から数える。
func seen_pictures() -> Array[int]:
	var seen := {}
	var histories := []
	if not run.is_empty():
		histories.append(run.run.get("history", []))
	for entry in records:
		if not entry.has("run"):
			continue
		histories.append(entry.run.get("history", []))
		if entry.cleared:
			for cup in Run.STAGES.size():
				seen[cup] = true
			if int(entry.run.get("level", 0)) == Run.MAX_LEVEL:
				seen[Story.FINAL_PICTURE] = true
	for history in histories:
		for h in history:
			if h.winner == Match.RED:
				seen[int(h.index)] = true
	# 直近のランしか残していなかった頃の保存は、解放状況からも補う
	if unlocked > 0:
		for cup in Run.STAGES.size():
			seen[cup] = true
	var result: Array[int] = []
	for index in Story.PICTURES.size():
		if seen.has(index):
			result.append(index)
	return result


## クリアしたことのある夜（酔度の番号、小さい順）。タイトルの絵を決める。
## 直近のランしか残していなかった頃の保存は、解放状況からも補う。
func cleared_nights() -> Array[int]:
	var seen := {}
	for night in unlocked:
		seen[night] = true
	for entry in records:
		if entry.has("run") and entry.cleared:
			seen[int(entry.run.get("level", 0))] = true
	var result: Array[int] = []
	for night in Run.MAX_LEVEL + 1:
		if seen.has(night):
			result.append(night)
	return result


## タイトルの絵の種類。中断中のランがあれば杯の進み具合、なければクリア状況で決まる。
func title_key() -> String:
	if not run.is_empty():
		return "run_early" if run.run.index < 3 else "run_late"
	var cleared := cleared_nights().size()
	if cleared > Run.MAX_LEVEL:
		return "all"
	return "some" if cleared > 0 else "new"


## cleared の酔度をクリアした。新しく解放されたら true。
## 上の酔度はもっと遊びたい人向けなので、選んでいる酔度は勝手に上げない。
func unlock(cleared: int) -> bool:
	var next := mini(cleared + 1, Run.MAX_LEVEL)
	if next <= unlocked:
		return false
	unlocked = next
	return true
