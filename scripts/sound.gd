## 音の管理。音は BGM・SE（効果音）・ボイスの3つのバスに分け、音量とミュートを設定で変えられる。
## 音源のファイルは assets/sound/<種類>/<id>.(ogg|mp3|wav) に置く。ファイルがない音は鳴らさない（無音）。
## 公開しているソースには音源を入れていないので、そのままでは何も鳴らない。
##   bgm/<id>    ループして1つだけ鳴る。id は BGMS（ogg か mp3。wav はループしない）
##   se/<id>     重ねて鳴らせる。id と音量の補正（dB）は SES
##   voice/<id>  ロゼのセリフ。id は opponent.gd の LINES のキーと同じ。新しい声が前の声を止める
extends Node

const KINDS := ["bgm", "se", "voice"]
const LABELS := {"bgm": "BGM", "se": "SE", "voice": "ボイス"}
const BUS := {"bgm": "BGM", "se": "SE", "voice": "Voice"}
const DIR := "res://assets/sound/"
const EXTENSIONS := ["ogg", "mp3", "wav"]
const SE_VOICES := 8
## 鳴らす場面の BGM（タイトルと対局）
const BGMS := ["title", "match"]
## SE の id と、音源ごとの音量の補正（dB）。鳴らす場面は main.gd。
const SES := {
	"click": -16.0,  ## ボタンを押す
	"place": -1.5,  ## 駒（グラス）を置く
	"flip": -13.0,  ## 裏返ったグラスが着地する。遠い列ほど高い音程で鳴らす
	"toast": -1.0,  ## 乾杯のカットイン
	"pour": -2.0,  ## 注ぎ替えのカットイン
	"bottomless": -1.0,  ## 底なしのカットイン
	"knock": -5.0,  ## 酔いつぶれて決着
	"win": -8.0,  ## 勝利
	"lose": -9.0,  ## 敗北
}

static var _cache := {}

var _se_players: Array[AudioStreamPlayer] = []
var _next := 0
var _bgm := AudioStreamPlayer.new()
var _voice := AudioStreamPlayer.new()
var _bgm_id := ""


func _init() -> void:
	for kind in KINDS:
		_ensure_bus(BUS[kind])
	_bgm.bus = BUS.bgm
	_voice.bus = BUS.voice
	add_child(_bgm)
	add_child(_voice)
	for i in SE_VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = BUS.se
		add_child(player)
		_se_players.append(player)


## 3つのバスの音量（0〜1）とミュートを反映する。
func apply(volume: Dictionary, muted: Dictionary) -> void:
	for kind in KINDS:
		set_volume(kind, volume.get(kind, 1.0))
		set_mute(kind, muted.get(kind, false))


func set_volume(kind: String, value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS[kind]), linear_to_db(maxf(value, 0.0001)))


func set_mute(kind: String, muted: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS[kind]), muted)


## SE を鳴らす。pitch は音の高さの倍率、gain_db は SES の補正に足す音量（dB）。
func play(id: String, pitch := 1.0, gain_db := 0.0) -> void:
	var stream := stream_of("se", id)
	if stream == null:
		return
	var player := _se_players[_next]
	_next = (_next + 1) % SE_VOICES
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = SES.get(id, 0.0) + gain_db
	player.play()


## BGM を切り替える。いま鳴っているのと同じ id なら続ける。音源がなければ止める。
func play_bgm(id: String) -> void:
	if id == _bgm_id:
		return
	_bgm_id = id
	var stream := stream_of("bgm", id)
	if stream == null:
		_bgm.stop()
		return
	stream = stream.duplicate()
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
	_bgm.stream = stream
	_bgm.play()


func stop_bgm() -> void:
	_bgm_id = ""
	_bgm.stop()


## ロゼのセリフの声。key は opponent.gd の LINES のキー。
func play_voice(key: String) -> void:
	var stream := stream_of("voice", key)
	if stream == null:
		return
	_voice.stream = stream
	_voice.play()


## 音源を探して読む。なければ null（無音）。
static func stream_of(kind: String, id: String) -> AudioStream:
	var key := kind + "/" + id
	if not _cache.has(key):
		_cache[key] = null
		for extension in EXTENSIONS:
			var path := "%s%s.%s" % [DIR, key, extension]
			if ResourceLoader.exists(path):
				_cache[key] = load(path)
				break
	return _cache[key]


## 音源を差し込む（テスト用）。
static func set_stream(kind: String, id: String, stream: AudioStream) -> void:
	_cache[kind + "/" + id] = stream


static func _ensure_bus(bus: String) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, "Master")
