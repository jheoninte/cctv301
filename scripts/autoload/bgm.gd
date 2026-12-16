extends Node
## Background music with crossfades. Tracks: res://assets/audio/bgm/<name>.ogg
## (missing files are ignored, so the game runs without music).
## Usage: Bgm.play("title"), Bgm.play("investigation", 2.0), Bgm.stop()

const DIR := "res://assets/audio/bgm/%s.ogg"
## Per-track loudness so quiet ambience and louder themes sit at a similar level.
const VOLUME_DB := {
	"title": -8.0,
	"prologue": -4.0,
	"investigation": -15.0,  # sits under the footage's own sound
	"investigation_night": -15.0,  # acts 2-3 investigation
	"briefing": -10.0,
	"interlude": -6.0,
	"report": -12.0,
	"solved": -8.0,
	"finale_epilogue": -8.0,
	"ending": -8.0,
	"confession": -8.0,
	"investigation_snow": -15.0,
	"interlude_act3": -6.0,
}
## Tracks that play once instead of looping.
const ONE_SHOT := ["prologue", "interlude", "finale_epilogue", "ending", "confession", "interlude_act3"]
const SILENT_DB := -60.0

var current := ""
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _tweens: Array[Tween] = [null, null]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.ensure_buses()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "BGM"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)


func has_track(track: String) -> bool:
	return ResourceLoader.exists(DIR % track)


func play(track: String, fade: float = 1.5) -> void:
	if track == current:
		return
	if not has_track(track):
		stop(fade)
		return
	current = track
	var stream: AudioStream = load(DIR % track)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = not (track in ONE_SHOT)
	_fade_out(_active, fade)
	_active = 1 - _active
	var p := _players[_active]
	p.stream = stream
	p.volume_db = SILENT_DB
	p.play()
	_fade(_active, float(VOLUME_DB.get(track, -10.0)), fade)


func stop(fade: float = 1.5) -> void:
	current = ""
	_fade_out(_active, fade)


func _fade_out(i: int, fade: float) -> void:
	if not _players[i].playing:
		return
	_fade(i, SILENT_DB, fade, true)


func _fade(i: int, to_db: float, fade: float, stop_after: bool = false) -> void:
	if _tweens[i]:
		_tweens[i].kill()
	var p := _players[i]
	var tw := create_tween()
	tw.tween_property(p, "volume_db", to_db, maxf(fade, 0.01))
	if stop_after:
		tw.tween_callback(p.stop)
	_tweens[i] = tw


func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
