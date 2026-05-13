extends Area2D

# ── Pickup Types ─────────────────────────────────────────
enum Type { HEALTH, STAMINA, SCORE_ORB }

@export var pickup_type : Type = Type.HEALTH

# ── Heal / restore amounts ────────────────────────────────
const HEAL_AMOUNT    = 25
const STAMINA_AMOUNT = 40.0
const SCORE_AMOUNT   = 250

# ── Bob animation ─────────────────────────────────────────
const BOB_HEIGHT = 6.0
const BOB_SPEED  = 2.5

var base_y       = 0.0
var bob_offset   = 0.0
var collected    = false

# ── Node References ───────────────────────────────────────
@onready var sprite    = $Sprite2D
@onready var anim      = $AnimationPlayer
@onready var pop_label = $Label

# ── Colors per type ───────────────────────────────────────
const TYPE_COLOR = {
    Type.HEALTH:    Color(0.9, 0.2, 0.2),
    Type.STAMINA:   Color(0.2, 0.5, 1.0),
    Type.SCORE_ORB: Color(1.0, 0.85, 0.0),
}

const TYPE_ICON = {
    Type.HEALTH:    "❤",
    Type.STAMINA:   "🛡",
    Type.SCORE_ORB: "★",
}

# ── Ready ─────────────────────────────────────────────────
func _ready():
    base_y     = global_position.y
    bob_offset = randf_range(0, TAU)   # Random phase so pickups don't sync

    sprite.modulate     = TYPE_COLOR[pickup_type]
    pop_label.text      = TYPE_ICON[pickup_type]
    pop_label.visible   = false

    body_entered.connect(_on_body_entered)

# ── Process: bob up and down ──────────────────────────────
func _process(delta):
    if collected:
        return
    bob_offset += BOB_SPEED * delta
    position.y  = base_y + sin(bob_offset) * BOB_HEIGHT

# ── Collected ─────────────────────────────────────────────
func _on_body_entered(body):
    if collected:
        return
    if not body.is_in_group("player"):
        return

    collected = true
    _apply_effect(body)
    _play_collect_vfx()

func _apply_effect(player):
    match pickup_type:
        Type.HEALTH:
            if player.has_method("heal"):
                player.heal(HEAL_AMOUNT)
            _show_pop_label("+%d HP" % HEAL_AMOUNT, TYPE_COLOR[Type.HEALTH])

        Type.STAMINA:
            if "stamina" in player:
                player.stamina = min(
                    player.stamina + STAMINA_AMOUNT,
                    player.MAX_STAMINA
                )
                player.emit_signal("stamina_changed", player.stamina)
            _show_pop_label("STAMINA!", TYPE_COLOR[Type.STAMINA])

        Type.SCORE_ORB:
            GameManager.add_score(SCORE_AMOUNT)
            _show_pop_label("+%d" % SCORE_AMOUNT, TYPE_COLOR[Type.SCORE_ORB])

# ── Pop Label (floating text) ─────────────────────────────
func _show_pop_label(text: String, color: Color):
    pop_label.text     = text
    pop_label.modulate = color
    pop_label.visible  = true

    var tween = create_tween()
    tween.set_parallel(true)
    tween.tween_property(pop_label, "position:y", pop_label.position.y - 40, 0.7)
    tween.tween_property(pop_label, "modulate:a", 0.0, 0.7)

# ── Collect VFX ───────────────────────────────────────────
func _play_collect_vfx():
    # Shrink and fade out
    var tween = create_tween()
    tween.set_parallel(true)
    tween.tween_property(sprite, "scale", Vector2(0.0, 0.0), 0.2)
    tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
    tween.set_parallel(false)
    tween.tween_callback(queue_free)