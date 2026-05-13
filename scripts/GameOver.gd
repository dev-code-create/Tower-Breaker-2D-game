extends CanvasLayer

# ── Node References ───────────────────────────────────────
@onready var title_label      = $Panel/VBox/TitleLabel
@onready var score_label      = $Panel/VBox/ScoreLabel
@onready var floor_label      = $Panel/VBox/FloorLabel
@onready var kills_label      = $Panel/VBox/KillsLabel
@onready var high_score_label = $Panel/VBox/HighScoreLabel
@onready var btn_retry        = $Panel/VBox/Buttons/BtnRetry
@onready var btn_menu         = $Panel/VBox/Buttons/BtnMenu
@onready var panel            = $Panel
@onready var bg_overlay       = $BGOverlay

# ── Ready ─────────────────────────────────────────────────
func _ready():
    bg_overlay.color   = Color(0, 0, 0, 0)
    panel.modulate.a   = 0.0
    panel.scale        = Vector2(0.7, 0.7)

    btn_retry.pressed.connect(_on_retry)
    btn_menu.pressed.connect(_on_menu)

    _populate_stats()
    _animate_in()

# ── Populate Stats ────────────────────────────────────────
func _populate_stats():
    score_label.text      = "SCORE       %d"    % GameManager.score
    floor_label.text      = "FLOOR       %d"    % GameManager.current_floor
    kills_label.text      = "KILLS       %d"    % GameManager.enemies_killed
    high_score_label.text = "BEST        %d"    % GameManager.high_score

    # Highlight new high score
    if GameManager.score >= GameManager.high_score:
        high_score_label.text  = "★  NEW BEST!  %d  ★" % GameManager.high_score
        high_score_label.modulate = Color(1.0, 0.85, 0.0)

# ── Animate In ────────────────────────────────────────────
func _animate_in():
    var tween = create_tween()
    tween.set_ease(Tween.EASE_OUT)
    tween.set_trans(Tween.TRANS_BACK)

    # Darken background first
    tween.tween_property(bg_overlay, "color:a", 0.65, 0.4)

    # Pop in the panel
    tween.set_parallel(true)
    tween.tween_property(panel, "modulate:a", 1.0, 0.35)
    tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.35)

# ── Buttons ───────────────────────────────────────────────
func _on_retry():
    GameManager.reset()
    _fade_out_to("res://scenes/Main.tscn")

func _on_menu():
    GameManager.reset()
    _fade_out_to("res://scenes/MainMenu.tscn")

func _fade_out_to(scene_path: String):
    var tween = create_tween()
    tween.tween_property(self, "modulate:a", 0.0, 0.4)
    await tween.finished
    get_tree().change_scene_to_file(scene_path)