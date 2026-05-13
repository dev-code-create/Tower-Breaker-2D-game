extends Enemy

# ── Boss: multi-phase, special moves ─────────────────────
enum Phase { ONE, TWO, THREE }
var phase: Phase = Phase.ONE

const PHASE2_THRESHOLD = 0.65   # 65% HP
const PHASE3_THRESHOLD = 0.30   # 30% HP

var dash_timer     = 0.0
var dash_cooldown  = 3.5
var is_dashing     = false
var rage_mode      = false

signal boss_phase_changed(new_phase)

func _ready():
    super._ready()
    max_hp        = 400
    hp            = max_hp
    speed         = 70.0
    damage        = 25
    attack_range  = 75.0
    attack_cooldown = 0.9

# ── Override physics for boss behavior ───────────────────
func _physics_process(delta):
    super._physics_process(delta)
    _check_phase_transition()
    _handle_dash(delta)

# ── Phase Transitions ────────────────────────────────────
func _check_phase_transition():
    var ratio = float(hp) / float(max_hp)

    if phase == Phase.ONE and ratio <= PHASE2_THRESHOLD:
        phase = Phase.TWO
        rage_mode = true
        speed += 25.0
        attack_cooldown -= 0.2
        emit_signal("boss_phase_changed", Phase.TWO)

    elif phase == Phase.TWO and ratio <= PHASE3_THRESHOLD:
        phase = Phase.THREE
        speed += 20.0
        attack_cooldown = 0.5
        damage += 10
        emit_signal("boss_phase_changed", Phase.THREE)

# ── Dash Attack ───────────────────────────────────────────
func _handle_dash(delta):
    if current_state == State.DEAD:
        return

    dash_timer -= delta
    if dash_timer <= 0.0 and player_ref != null:
        dash_timer = dash_cooldown
        _do_dash()

func _do_dash():
    if player_ref == null:
        return
    is_dashing = true
    var dir = sign(player_ref.global_position.x - global_position.x)
    velocity.x = dir * 450.0
    velocity.y = -200.0
    anim_player.play("dash")
    await get_tree().create_timer(0.4).timeout
    is_dashing = false

# ── Override attack for boss ──────────────────────────────
func _do_attack():
    super._do_attack()
    # Phase 3: AoE slam
    if phase == Phase.THREE:
        _ground_slam()

func _ground_slam():
    anim_player.play("slam")
    # Damage all players in slam radius
    var bodies = $SlamArea.get_overlapping_bodies()
    for body in bodies:
        if body.is_in_group("player"):
            body.take_damage(damage + 15, global_position)