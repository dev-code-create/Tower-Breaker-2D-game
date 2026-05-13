extends Node2D

# ── Exported Scenes (These create the boxes in the Inspector) ─
@export var floor_scene      : PackedScene
@export var boss_floor_scene : PackedScene
@export var guard_scene      : PackedScene
@export var heavy_guard_scene: PackedScene
@export var boss_scene       : PackedScene

const BOSS_EVERY = 5   # Boss spawns every 5 floors

var current_floor   = 0
var enemies_alive   = 0
var floor_cleared   = false

# ── Signals ──────────────────────────────────────────────
signal floor_started(floor_num)
signal floor_cleared(floor_num)
signal boss_started(floor_num)

# ── Node References ──────────────────────────────────────
@onready var player = $Player
@onready var camera = $Camera2D
@onready var pickup_spawner = $PickupSpawner
@onready var hud = $HUD   

# ── Start Game ───────────────────────────────────────────
func _ready():
    _load_floor(1)

# ── Load Floor ───────────────────────────────────────────
func _load_floor(floor_num: int):
    current_floor = floor_num
    floor_cleared = false
    enemies_alive = 0

    # Clear old floor
    for child in $FloorContainer.get_children():
        child.queue_free()

    var is_boss = (floor_num % BOSS_EVERY == 0)
    var floor_instance

    if is_boss:
        floor_instance = boss_floor_scene.instantiate()
        emit_signal("boss_started", floor_num)
    else:
        floor_instance = floor_scene.instantiate()
        emit_signal("floor_started", floor_num)

    $FloorContainer.add_child(floor_instance)

    # Reset player position
    player.global_position = floor_instance.get_node("PlayerSpawn").global_position
    player.velocity        = Vector2.ZERO

    # Update HUD and GameManager
    hud.update_floor(floor_num)
    # GameManager.set_floor(floor_num) # Uncomment this if you have a GameManager setup

    # Spawn enemies
    if is_boss:
        var boss = _spawn_boss(floor_instance)
        hud.connect_boss(boss)
    else:
        _spawn_enemies(floor_instance, floor_num)

# ── Spawn Enemies ─────────────────────────────────────────
func _spawn_enemies(floor_instance: Node, floor_num: int):
    var spawn_points = floor_instance.get_node("EnemySpawns").get_children()
    var heavy_count  = floor_num / 3   # More heavies as floors increase

    for i in spawn_points.size():
        var enemy_scene = heavy_guard_scene if i < heavy_count else guard_scene
        var enemy = enemy_scene.instantiate()
        floor_instance.add_child(enemy)
        enemy.global_position = spawn_points[i].global_position
        enemy.enemy_died.connect(_on_enemy_died)
        enemies_alive += 1

# ── Spawn Boss ────────────────────────────────────────────
func _spawn_boss(floor_instance: Node):
    var spawn = floor_instance.get_node("BossSpawn")
    var boss  = boss_scene.instantiate()
    floor_instance.add_child(boss)
    boss.global_position = spawn.global_position
    
    # Connect to the new Boss Death function
    boss.enemy_died.connect(_on_boss_died)
    boss.boss_phase_changed.connect(_on_boss_phase_changed)
    enemies_alive = 1
    
    return boss # Returns boss so the HUD can connect to it

# ── Enemy Died ────────────────────────────────────────────
func _on_enemy_died(pos: Vector2):
    enemies_alive -= 1
    # GameManager.add_kill() # Uncomment if you have a GameManager
    pickup_spawner.try_spawn(pos, current_floor)

    if enemies_alive <= 0:
        _on_floor_complete()

# ── Boss Died ─────────────────────────────────────────────
func _on_boss_died(pos: Vector2):
    pickup_spawner.force_spawn_health(pos)
    hud.disconnect_boss()
    _on_floor_complete()

# ── Floor Complete ────────────────────────────────────────
func _on_floor_complete():
    floor_cleared = true
    emit_signal("floor_cleared", current_floor)
    await get_tree().create_timer(1.5).timeout
    _load_floor(current_floor + 1)

# ── Boss Phase ────────────────────────────────────────────
func _on_boss_phase_changed(new_phase):
    _shake_camera(0.5, 12.0)

# ── Camera Shake ─────────────────────────────────────────
func _shake_camera(duration: float, intensity: float):
    var original_offset = camera.offset
    var elapsed = 0.0

    while elapsed < duration:
        var shake = Vector2(
            randf_range(-intensity, intensity),
            randf_range(-intensity, intensity)
        )
        camera.offset = original_offset + shake
        elapsed += get_process_delta_time()
        await get_tree().process_frame

    camera.offset = original_offset