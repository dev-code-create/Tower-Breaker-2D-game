extends Node
# ── Autoload Singleton: global game state ────────────────

signal game_over
signal game_won

var current_floor = 0
var score         = 0
var enemies_killed = 0
var high_score    = 0

const SAVE_PATH = "user://save_data.cfg"

# ── Score ─────────────────────────────────────────────────
func add_score(points: int):
    score += points
    if score > high_score:
        high_score = score

func add_kill():
    enemies_killed += 1
    add_score(100 + (current_floor * 10))

# ── Floor Progress ────────────────────────────────────────
func set_floor(floor_num: int):
    current_floor = floor_num
    add_score(500)   # Floor clear bonus

# ── Save / Load ───────────────────────────────────────────
func save():
    var cfg = ConfigFile.new()
    cfg.set_value("game", "high_score", high_score)
    cfg.save(SAVE_PATH)

func load_data():
    var cfg = ConfigFile.new()
    if cfg.load(SAVE_PATH) == OK:
        high_score = cfg.get_value("game", "high_score", 0)

# ── Reset ─────────────────────────────────────────────────
func reset():
    score          = 0
    enemies_killed = 0
    current_floor  = 0

# ── Game Over ─────────────────────────────────────────────
func trigger_game_over():
    save()
    emit_signal("game_over")

# ── Win ───────────────────────────────────────────────────
func trigger_win():
    save()
    emit_signal("game_won")