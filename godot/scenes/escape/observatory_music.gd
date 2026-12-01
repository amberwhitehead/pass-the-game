extends Node
## Plays the Observatory's track only while the player is inside that chamber (and not
## at a table), fading in and out. The player is built on entering and freed on leaving.

const MusicPlayer := preload("res://audio/music/music_player.gd")
const Song := preload("res://scenes/escape/observatory_song.gd")
const HALF := 3.15
const FADE := 1.2

var music: Node
var _leaving := 0.0


func is_playing() -> bool:
	return music != null and music.current != ""


func _process(delta: float) -> void:
	if _inside() and not MiniGames.is_running():
		if music == null:
			music = MusicPlayer.new()
			music.songs = Song.all()
			add_child(music)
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
