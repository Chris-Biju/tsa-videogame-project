extends AudioStreamPlayer
## Autoload "MusicPlayer". Plays background music across every screen.
## Default: cycles through all tracks. Optional: MusicPlayer.play_track("colony")
## to loop one track, MusicPlayer.play_playlist() to go back to cycling.

const MUSIC_DIR := "res://Assets/Audio/Music/"
const TRACKS := {
	"menu": "night_lights.mp3",
	"colony": "at_the_end_of_hope.ogg",
	"calm": "this_sky_of_mine.ogg",
}
const PLAYLIST: Array[String] = ["menu", "colony", "calm"]

var _playlist_index := 0
var _single_track := false
var _current := ""


func _ready() -> void:
	# Create the Music bus in code so no bus layout file is needed.
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")
	bus = "Music"
	volume_db = -8.0
	finished.connect(_on_finished)
	play_playlist()


func play_playlist() -> void:
	_single_track = false
	_play(PLAYLIST[_playlist_index])


func play_track(track_name: String) -> void:
	if not TRACKS.has(track_name):
		push_warning("MusicPlayer: unknown track '%s'" % track_name)
		return
	_single_track = true
	if track_name == _current and playing:
		return
	_play(track_name)


func set_music_volume(linear: float) -> void:
	# linear is 0.0 to 1.0, for example from an HSlider
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(linear))


func _play(track_name: String) -> void:
	var path: String = MUSIC_DIR + TRACKS[track_name]
	if not ResourceLoader.exists(path):
		push_warning("MusicPlayer: missing file " + path)
		return
	_current = track_name
	stream = load(path)
	play()


func _on_finished() -> void:
	if _single_track:
		play()
	else:
		_playlist_index = (_playlist_index + 1) % PLAYLIST.size()
		_play(PLAYLIST[_playlist_index])
