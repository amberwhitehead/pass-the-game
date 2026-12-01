extends Node
## Plays the Observatory's track only while the player is inside that chamber (and not
## at a table), fading in and out. The player is built on entering and freed on leaving.

const MusicPlayer := preload("res://audio/music/music_player.gd")
const Song := preload("res://scenes/escape/observatory_song.gd")
const HALF := 3.15
const FADE := 1.2

const TEMPO_STEP := 0.05
const TEMPO_LIMIT := 3            ## Steps either side of the written 122 bpm.
## How far each wobble setting pushes the time forward and back.
const WOBBLE := [0.0, 0.02, 0.045, 0.08]
const WOBBLE_RATE := 0.9

var music: Node
var tempo_step := 0
var wobble := 0
var tracks := [false, false, false, false]  ## Which extras are added (Song.EXTRAS).
var _leaving := 0.0
var _clock := 0.0


func is_playing() -> bool:
	return music != null and music.current != ""


func tempo() -> float:
	return 1.0 + tempo_step * TEMPO_STEP


func bpm() -> int:
	return roundi(float(Song.all().den.tempo) * tempo())


## Each returns false when there is nowhere further to go.
func change_tempo(by: int) -> bool:
	var next := clampi(tempo_step + by, -TEMPO_LIMIT, TEMPO_LIMIT)
	var moved := next != tempo_step
	tempo_step = next
	return moved


func change_wobble(by: int) -> bool:
	var next := clampi(wobble + by, 0, WOBBLE.size() - 1)
	var moved := next != wobble
	wobble = next
	return moved


func toggle_track(index: int) -> bool:
	tracks[index] = not tracks[index]
	return true


## The speed right now, the wobble included.
func speed_now() -> float:
	return tempo() * (1.0 + WOBBLE[wobble] * sin(TAU * WOBBLE_RATE * _clock))


func _mix() -> void:
	for i in tracks.size():
		var gain := 1.0 if tracks[i] else 0.0
		if music.channel_gains.get(Song.FIRST_EXTRA + i, -1.0) != gain:
			music.set_channel_gain(Song.FIRST_EXTRA + i, gain)


func _process(delta: float) -> void:
	_clock += delta
	if music:
		music.speed = speed_now()
		_mix()
	if _inside() and not MiniGames.is_running():
		if music == null:
			music = MusicPlayer.new()
			music.songs = Song.all()
			add_child(music)
			_mix()   # extras silent from the first note
		if music.current == "":
			music.play("den", FADE)
		_leaving = 0.0
		return
	if music == null:
		return
	if music.current != "":
		music.stop(FADE)
	_leaving += delta
	if _leaving > FADE + 0.3:
		music.queue_free()
		music = null


func _inside() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var offset: Vector3 = camera.global_position - (get_parent() as Node3D).global_position
	# The chamber's mouth is at +Z, on the hall's north wall.
	return absf(offset.x) < HALF and offset.z < HALF and offset.z > -HALF
