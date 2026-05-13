extends CharacterBody2D

# ── Constants ──────────────────────────────────────────
const SPEED         = 180.0
const JUMP_VELOCITY = -420.0
const GRAVITY       = 900.0

const ATTACK_DURATION  = 0.35
const BLOCK_DRAIN_RATE = 30.0
const BLOCK_REGEN_RATE = 20.0
const MAX_STAMINA      = 100.0
const COMBO_WINDOW     = 0.6
const MAX_COMBO        = 3

# ── State Machine ───────────────────────────────────────
enum State { IDLE, RUN, JUMP, ATTACK, BLOCK, HURT, DEAD }
var current_state: State = State.IDLE

# ── Stats ───────────────────────────────────────────────
var max_hp      = 100
var hp          = 100
var stamina     = MAX_STAMINA
var combo_count = 0
var combo_timer = 0.0
var attack_timer = 0.0
var hurt_timer  = 0.0
var is_blocking = false
var is_dead     = false

# ── Signals ─────────────────────────────────────────────
signal health_changed(new_hp, max_hp)
signal stamina_changed(new_stamina)
signal combo_updated(count)
signal player_died

# ── Node References ─────────────────────────────────────
@onready var sprite      = $Sprite2D
@onready var anim_player = $AnimationPlayer
@onready var attack_ray  = $AttackRaycast
@onready var hitbox      = $Hitbox
@onready var hurt_box    = $HurtBox

# ── Ready ───────────────────────────────────────────────
func _ready():
	hurt_box.body_entered.connect(_on_hurt_box_entered)
	hitbox.monitoring = false

# ── Physics Process ─────────────────────────────────────
func _physics_process(delta):
	if is_dead:
		return

	_apply_gravity(delta)
	_tick_timers(delta)

	match current_state:
		State.IDLE, State.RUN:
			_handle_movement()
			_handle_attack_input()
			_handle_block_input(delta)
		State.JUMP:
			_handle_movement()
			_handle_attack_input()
		State.ATTACK:
			_handle_attack_state(delta)
		State.BLOCK:
			_handle_block_state(delta)
		State.HURT:
			_handle_hurt_state(delta)
		State.DEAD:
			pass

	move_and_slide()
	_update_animation()

# ── Gravity ─────────────────────────────────────────────
func _apply_gravity(delta):
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		if current_state == State.JUMP:
			_change_state(State.IDLE)

# ── Timers ───────────────────────────────────────────────
func _tick_timers(delta):
	if combo_count > 0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo_count = 0
			emit_signal("combo_updated", combo_count)

	if not is_blocking and stamina < MAX_STAMINA:
		stamina = min(stamina + BLOCK_REGEN_RATE * delta, MAX_STAMINA)
		emit_signal("stamina_changed", stamina)

# ── Movement ─────────────────────────────────────────────
func _handle_movement():
	var dir = Input.get_axis("move_left", "move_right")

	if dir != 0:
		velocity.x = dir * SPEED
		sprite.flip_h = dir < 0
		_change_state(State.RUN)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		if is_on_floor():
			_change_state(State.IDLE)

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		_change_state(State.JUMP)

# ── Attack ───────────────────────────────────────────────
func _handle_attack_input():
	if Input.is_action_just_pressed("attack"):
		_start_attack()

func _start_attack():
	combo_count  = min(combo_count + 1, MAX_COMBO)
	combo_timer  = COMBO_WINDOW
	attack_timer = ATTACK_DURATION
	hitbox.monitoring = true
	emit_signal("combo_updated", combo_count)
	_change_state(State.ATTACK)

func _handle_attack_state(delta):
	attack_timer -= delta
	velocity.x = move_toward(velocity.x, 0, SPEED * 2)

	if attack_ray.is_colliding():
		var body = attack_ray.get_collider()
		if body.has_method("take_damage"):
			var dmg = 10 + (combo_count * 5)
			body.take_damage(dmg, global_position)

	if attack_timer <= 0.0:
		hitbox.monitoring = false
		_change_state(State.IDLE)

# ── Block ────────────────────────────────────────────────
func _handle_block_input(delta):
	if Input.is_action_pressed("block") and stamina > 0:
		is_blocking = true
		stamina = max(stamina - BLOCK_DRAIN_RATE * delta, 0.0)
		emit_signal("stamina_changed", stamina)
		_change_state(State.BLOCK)
	else:
		is_blocking = false

func _handle_block_state(delta):
	velocity.x = move_toward(velocity.x, 0, SPEED * 3)
	if not Input.is_action_pressed("block") or stamina <= 0:
		is_blocking = false
		_change_state(State.IDLE)
	else:
		stamina = max(stamina - BLOCK_DRAIN_RATE * delta, 0.0)
		emit_signal("stamina_changed", stamina)

# ── Hurt ─────────────────────────────────────────────────
func _handle_hurt_state(delta):
	hurt_timer -= delta
	velocity.x = move_toward(velocity.x, 0, SPEED)
	if hurt_timer <= 0.0:
		_change_state(State.IDLE)

func _on_hurt_box_entered(body):
	if body.has_method("get_damage"):
		take_damage(body.get_damage(), body.global_position)

# ── Damage & Death ───────────────────────────────────────
func take_damage(amount: int, source_pos: Vector2):
	if is_dead or current_state == State.HURT:
		return

	if is_blocking:
		amount = int(amount * 0.2)   # Block reduces 80% damage

	hp = max(hp - amount, 0)
	emit_signal("health_changed", hp, max_hp)

	var dir = sign(global_position.x - source_pos.x)
	velocity.x = dir * 250
	velocity.y = -150

	if hp <= 0:
		_die()
	else:
		hurt_timer = 0.4
		_change_state(State.HURT)

func _die():
	is_dead = true
	_change_state(State.DEAD)
	emit_signal("player_died")

func heal(amount: int):
	hp = min(hp + amount, max_hp)
	emit_signal("health_changed", hp, max_hp)

# ── Animation ────────────────────────────────────────────
func _update_animation():
	match current_state:
		State.IDLE:   anim_player.play("idle")
		State.RUN:    anim_player.play("run")
		State.JUMP:   anim_player.play("jump")
		State.ATTACK:
			match combo_count:
				1: anim_player.play("attack_1")
				2: anim_player.play("attack_2")
				3: anim_player.play("attack_3")
		State.BLOCK:  anim_player.play("block")
		State.HURT:   anim_player.play("hurt")
		State.DEAD:   anim_player.play("death")

# ── Helpers ───────────────────────────────────────────────
func _change_state(new_state: State):
	if current_state == new_state:
		return
	current_state = new_state
