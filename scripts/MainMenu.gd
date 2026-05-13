extends CanvasLayer

# ── Node References ───────────────────────────────────────
@onready var btn_play      = $CenterContainer/VBox/BtnPlay
@onready var btn_settings  = $CenterContainer/VBox/BtnSettings
@onready var btn_quit      = $CenterContainer/VBox/BtnQuit
@onready var high_score_label = $TopBar/HighScoreLabel
@onready var title_label   = $TitleSection/TitleLabel
@onready var subtitle_label = $TitleSection/SubtitleLabel
@onready var anim_player   = $AnimationPlayer
@onready var settings_panel = $SettingsPanel

# ── Ready ─────────────────────────────────────────────────
func _ready():
    GameManager.load_data()
    high_score_label.text = "BEST  %d" % GameManager.high_score

    btn_play.pressed.connect(_on_play)
    btn_settings.pressed.connect(_on_settings)
    btn_quit.pressed.connect(_on_quit)

    settings_panel.visible = false
    _animate_title_in()

# ── Title Entrance Animation ──────────────────────────────
func _animate_title_in():
    title_label.modulate.a    = 0.0
    subtitle_label.modulate.a = 0.0
    btn_play.modulate.a       = 0.0
    btn_settings.modulate.a   = 0.0
    btn_quit.modulate.a       = 0.0

    var tween = create_tween()
    tween.set_ease(Tween.EASE_OUT)
    tween.set_trans(Tween.TRANS_BACK)

    # Staggered fade in
    tween.tween_property(title_label,    "modulate:a", 1.0, 0.5)
    tween.tween_property(subtitle_label, "modulate:a", 1.0, 0.4)
    tween.tween_interval(0.1)
    tween.tween_property(btn_play,       "modulate:a", 1.0, 0.3)
    tween.tween_interval(0.05)
    tween.tween_property(btn_settings,   "modulate:a", 1.0, 0.3)
    tween.tween_interval(0.05)
    tween.tween_property(btn_quit,       "modulate:a", 1.0, 0.3)

# ── Button Handlers ───────────────────────────────────────
func _on_play():
    GameManager.reset()
    var tween = create_tween()
    tween.tween_property(self, "modulate:a", 0.0, 0.4)
    await tween.finished
    get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _on_settings():
    settings_panel.visible = not settings_panel.visible
    var tween = create_tween()
    if settings_panel.visible:
        settings_panel.modulate.a = 0.0
        tween.tween_property(settings_panel, "modulate:a", 1.0, 0.25)
    else:
        tween.tween_property(settings_panel, "modulate:a", 0.0, 0.2)
        await tween.finished
        settings_panel.visible = false

func _on_quit():
    get_tree().quit()