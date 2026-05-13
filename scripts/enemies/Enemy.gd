extends CharacterBody2D
class_name Enemy

# ── Constants ────────────────────────────────────────────
const GRAVITY = 900.0

# ── Exported Stats ───────────────────────────────────────
@export var max_hp    = 60
@export var speed     = 80.0
@export var damage    = 12
@export var attack_range = 60.0
@export var attack_cooldown = 1.2

# ── State Machine ────────────────────────────────────────
enum State { IDLE, PATROL, CHASE, ATTACK, HURT, DEAD }
var current_state: State = State.IDLE

# ── Runtime Vars ─────────────────────────────────────────
var hp              = max_hp
var attack_timer    = 0.0
var hurt_timer      = 0.0
var patrol_dir      = 1
var patrol_timer    = 0.0
var player_ref      = null

# ── Signals ──────────────────────────────────────────────
signal enemy_died(pos)

# ── Node References ──────────────────────────────────────
@onready var sprite        = $Sprite2D
@onready var anim_player   = $AnimationPlayer
@onready var detection_area = $DetectionArea
@onready var attack_area   = $AttackArea
@onready var wall_ray      = $WallRay
@onready var edge_ray      = $EdgeRay

# ── Ready ────────────────────────────────────────────────
func _ready():
    hp = max_hp
    detection_area.body_entered.connect(_on_player_detected)
    detection_area.body_exited.connect(_on_player_lost)
    attack_area.body_entered.connect(_on_attack_area_entered)

# ── Physics Process ──────────────────────────────────────
func _physics_process(delta):
    if current_state == State.DEAD:
        return

    _apply_gravity(delta)

    match current_state:
        State.IDLE:
            _handle_idle(delta)
        State.PATROL:
            _handle_patrol(delta)
        State.CHASE:
            _handle_chase(delta)
        State.ATTACK:
            _handle_attack(delta)
        State.HURT:
            _handle_hurt(delta)

    move_and_slide()
    _update_animation()

# ── Gravity ──────────────────────────────────────────────
func _apply_gravity(delta):
    if not is_on_floor():
        velocity.y += GRAVITY * delta

# ── Idle ─────────────────────────────────────────────────
func _handle_idle(delta):
    velocity.x = move_toward(velocity.x, 0, speed)
    patrol_timer -= delta
    if patrol_timer <= 0.0:
        patrol_timer = randf_range(1.5, 3.0)
        _change_state(State.PATROL)

# ── Patrol ───────────────────────────────────────────────
func _handle_patrol(delta):
    patrol_timer -= delta

    # Flip at walls or edges
    if wall_ray.is_colliding() or not edge_ray.is_colliding():
        patrol_dir *= -1
        wall_ray.scale.x *= -1
        edge_ray.scale.x *= -1

    velocity.x = patrol_dir * (speed * 0.5)
    sprite.flip_h = patrol_dir < 0

    if patrol_timer <= 0.0:
        _change_state(State.IDLE)
        patrol_timer = randf_range(1.0, 2.0)

# ── Chase ────────────────────────────────────────────────
func _handle_chase(delta):
    if player_ref == null:
        _change_state(State.PATROL)
        return

    var dist = global_position.distance_to(player_ref.global_position)

    if dist <= attack_range:
        _change_state(State.ATTACK)
        return

    var dir = sign(player_ref.global_position.x - global_position.x)
    velocity.x = dir * speed
    sprite.flip_h = dir < 0

# ── Attack ───────────────────────────────────────────────
func _handle_attack(delta):
    velocity.x = move_toward(velocity.x, 0, speed * 2)
    attack_timer -= delta

    if attack_timer <= 0.0:
        _do_attack()
        attack_timer = attack_cooldown

    # Resume chase if player moved away
    if player_ref != null:
        var dist = global_position.distance_to(player_ref.global_position)
        if dist > attack_range * 1.5:
            _change_state(State.CHASE)

func _do_attack():
    if player_ref and player_ref.has_method("take_damage"):
        var dist = global_position.distance_to(player_ref.global_position)
        if dist <= attack_range:
            player_ref.take_damage(damage, global_position)
    anim_player.play("attack")

# ── Hurt ─────────────────────────────────────────────────
func _handle_hurt(delta):
    hurt_timer -= delta
    velocity.x = move_toward(velocity.x, 0, speed)
    if hurt_timer <= 0.0:
        if player_ref != null:
            _change_state(State.CHASE)
        else:
            _change_state(State.PATROL)

# ── Damage ───────────────────────────────────────────────
func take_damage(amount: int, source_pos: Vector2):
    if current_state == State.DEAD:
        return

    hp = max(hp - amount, 0)

    var dir = sign(global_position.x - source_pos.x)
    velocity.x = dir * 200
    velocity.y = -100

    if hp <= 0:
        _die()
    else:
        hurt_timer = 0.3
        _change_state(State.HURT)

func get_damage() -> int:
    return damage

func _die():
    _change_state(State.DEAD)
    emit_signal("enemy_died", global_position)
    anim_player.play("death")
    await anim_player.animation_finished
    queue_free()

# ── Detection ────────────────────────────────────────────
func _on_player_detected(body):
    if body.is_in_group("player"):
        player_ref = body
        _change_state(State.CHASE)

func _on_player_lost(body):
    if body.is_in_group("player"):
        player_ref = null
        _change_state(State.PATROL)

func _on_attack_area_entered(body):
    if body.is_in_group("player") and current_state == State.CHASE:
        _change_state(State.ATTACK)

# ── Animation ────────────────────────────────────────────
func _update_animation():
    match current_state:
        State.IDLE:    anim_player.play("idle")
        State.PATROL:  anim_player.play("walk")
        State.CHASE:   anim_player.play("run")
        State.ATTACK:  pass   # handled in _do_attack()
        State.HURT:    anim_player.play("hurt")
        State.DEAD:    pass   # handled in _die()

# ── Helpers ───────────────────────────────────────────────
func _change_state(new_state: State):
    if current_state == new_state:
        return
    current_state = new_state