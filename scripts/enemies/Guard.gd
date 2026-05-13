extends Enemy

# ── Guard: basic melee enemy ─────────────────────────────
func _ready():
    super._ready()
    max_hp        = 60
    hp            = max_hp
    speed         = 85.0
    damage        = 10
    attack_range  = 55.0
    attack_cooldown = 1.0