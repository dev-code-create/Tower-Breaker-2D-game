extends Enemy

# ── HeavyGuard: slow, high damage, armored ───────────────
const ARMOR_REDUCTION = 0.4   # Reduces incoming damage by 40%

func _ready():
    super._ready()
    max_hp        = 120
    hp            = max_hp
    speed         = 55.0
    damage        = 22
    attack_range  = 65.0
    attack_cooldown = 1.8

# Override take_damage to apply armor
func take_damage(amount: int, source_pos: Vector2):
    var reduced = int(amount * (1.0 - ARMOR_REDUCTION))
    super.take_damage(reduced, source_pos)