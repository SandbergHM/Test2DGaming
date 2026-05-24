extends Node
## Plays one-shot SFX from assets/audio/sfx/*.wav (regenerate via tools/generate_sfx.py).

const POOL_SIZE := 10

const SFX_CAST_BOLT := preload("res://assets/audio/sfx/cast_bolt.wav")
const SFX_CAST_BURST := preload("res://assets/audio/sfx/cast_burst.wav")
const SFX_CAST_WELL := preload("res://assets/audio/sfx/cast_well.wav")
const SFX_HIT := preload("res://assets/audio/sfx/hit.wav")
const SFX_CRIT := preload("res://assets/audio/sfx/crit.wav")
const SFX_ENEMY_DEATH := preload("res://assets/audio/sfx/enemy_death.wav")
const SFX_ROOM_CLEAR := preload("res://assets/audio/sfx/room_clear.wav")
const SFX_REWARD_PICK := preload("res://assets/audio/sfx/reward_pick.wav")
const SFX_SYNERGY_UNLOCK := preload("res://assets/audio/sfx/synergy_unlock.wav")

var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = &"Master"
		add_child(player)
		_players.append(player)


func play_cast(spell_id: String = "") -> void:
	match spell_id:
		SpellRegistry.BURST:
			_play_stream(SFX_CAST_BURST, -6.0)
		SpellRegistry.WELL:
			_play_stream(SFX_CAST_WELL, -7.0)
		SpellRegistry.GRAPPLE:
			_play_stream(SFX_CAST_BURST, -4.0, randf_range(1.15, 1.28))
		_:
			_play_stream(SFX_CAST_BOLT, -5.0)


func play_hit(_damage: int = 10) -> void:
	_play_stream(SFX_HIT, -8.0, randf_range(0.92, 1.08))


func play_player_hurt() -> void:
	_play_stream(SFX_HIT, -3.0, randf_range(0.75, 0.85))


func play_crit_hit(_damage: int = 10) -> void:
	_play_stream(SFX_CRIT, -4.0, randf_range(0.95, 1.05))


func play_enemy_death() -> void:
	_play_stream(SFX_ENEMY_DEATH, -7.0, randf_range(0.9, 1.05))


func play_room_clear() -> void:
	_play_stream(SFX_ROOM_CLEAR, -5.0)


func play_reward_pick() -> void:
	_play_stream(SFX_REWARD_PICK, -5.0)


func play_synergy_unlock() -> void:
	_play_stream(SFX_SYNERGY_UNLOCK, -4.0)


func _play_stream(stream: AudioStream, volume_db: float, pitch: float = 1.0) -> void:
	var player := _borrow_player()
	if player == null or stream == null:
		return
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func _borrow_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	return _players[0]
