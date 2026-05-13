extends Node
# ── Attach to FloorManager or enemy death handler ────────

const PICKUP_SCENE = preload("res://scenes/Pickup.tscn")

# ── Drop Weights ──────────────────────────────────────────
# health=50%, stamina=25%, score=25%
const DROP_TABLE = [
    { "type": Pickup.Type.HEALTH,    "weight": 50 },
    { "type": Pickup.Type.STAMINA,   "weight": 25 },
    { "type": Pickup.Type.SCORE_ORB, "weight": 25 },
]

const BASE_DROP_CHANCE = 0.40   # 40% chance on enemy death

# ── Spawn from enemy death ────────────────────────────────
func try_spawn(pos: Vector2, floor_num: int = 1):
    # Increase drop chance slightly per floor
    var drop_chance = BASE_DROP_CHANCE + (floor_num * 0.01)
    drop_chance = min(drop_chance, 0.70)

    if randf() > drop_chance:
        return

    var pickup = PICKUP_SCENE.instantiate()
    pickup.pickup_type = _roll_drop_table()
    get_tree().current_scene.add_child(pickup)
    pickup.global_position = pos + Vector2(randf_range(-20, 20), -10)

# ── Weighted Random Roll ──────────────────────────────────
func _roll_drop_table() -> Pickup.Type:
    var total = 0
    for entry in DROP_TABLE:
        total += entry["weight"]

    var roll = randi_range(0, total - 1)
    var cumulative = 0

    for entry in DROP_TABLE:
        cumulative += entry["weight"]
        if roll < cumulative:
            return entry["type"]

    return Pickup.Type.HEALTH   # Fallback

# ── Force spawn (boss death, guaranteed drop) ─────────────
func force_spawn_health(pos: Vector2):
    var pickup = PICKUP_SCENE.instantiate()
    pickup.pickup_type = Pickup.Type.HEALTH
    get_tree().current_scene.add_child(pickup)
    pickup.global_position = pos