extends CanvasLayer

# ── Node References ──────────────────────────────────────
@onready var hp_bar          = $TopBar/HPSection/HPBar
@onready var hp_label        = $TopBar/HPSection/HPLabel
@onready var stamina_bar     = $TopBar/StaminaSection/StaminaBar
@onready var combo_label     = $ComboLabel
@onready var floor_label     = $FloorLabel
@onready var boss_section    = $BossSection
@onready var boss_bar        = $BossSection/BossBar
@onready var boss_name_label = $BossSection/BossName
@onready var dmg_overlay     = $DamageOverlay

# ── Internal State ────────────────────────────────────────
var combo_hide_timer  = 0.0
var overlay_tween     : Tween = null

# ── Ready ─────────────────────────────────────────────────
func _ready():
    combo_label.visible   = false
    boss_section.visible  = false
    dmg_overlay.color     = Color(1, 0, 0, 0)

    # Anchors for floor label: top center
    floor_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
    floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    # Combo label: screen center-ish
    combo_label.set_anchors_preset(Control.PRESET_CENTER)

# ── Process ───────────────────────────────────────────────
func _process(delta):
    if combo_hide_timer > 0:
        combo_hide_timer -= delta
        if combo_hide_timer <= 0:
            var tween = create_tween()
            tween.tween_property(combo_label, "modulate:a", 0.0, 0.3)
            await tween.finished
            combo_label.visible = false
            combo_label.modulate.a = 1.0

# ── Connect Player ────────────────────────────────────────
func connect_player(player: CharacterBody2D):
    player.health_changed.connect(_on_health_changed)
    player.stamina_changed.connect(_on_stamina_changed)
    player.combo_updated.connect(_on_combo_updated)
    player.player_died.connect(_on_player_died)

# ── Connect Boss ──────────────────────────────────────────
func connect_boss(boss):
    boss_section.visible = true
    boss_name_label.text = "⚔  FLOOR GUARDIAN  ⚔"
    boss_bar.value       = 100

    boss.health_changed.connect(_on_boss_health_changed)
    boss.boss_phase_changed.connect(_on_boss_phase_changed)

func disconnect_boss():
    var tween = create_tween()
    tween.tween_property(boss_section, "modulate:a", 0.0, 0.5)
    await tween.finished
    boss_section.visible   = false
    boss_section.modulate.a = 1.0

# ── Health ────────────────────────────────────────────────
func _on_health_changed(new_hp: int, max_hp: int):
    var pct = (float(new_hp) / float(max_hp)) * 100.0

    var tween = create_tween()
    tween.tween_property(hp_bar, "value", pct, 0.2)

    # Color shift: green → yellow → red
    if pct > 50:
        hp_bar.modulate = Color(0.2, 1.0, 0.3)
    elif pct > 25:
        hp_bar.modulate = Color(1.0, 0.85, 0.0)
    else:
        hp_bar.modulate = Color(1.0, 0.15, 0.15)
        _flash_damage_overlay()

    hp_label.text = "HP  %d / %d" % [new_hp, max_hp]

# ── Damage Overlay Flash ──────────────────────────────────
func _flash_damage_overlay():
    if overlay_tween and overlay_tween.is_running():
        overlay_tween.kill()

    overlay_tween = create_tween()
    overlay_tween.tween_property(dmg_overlay, "color:a", 0.35, 0.05)
    overlay_tween.tween_property(dmg_overlay, "color:a", 0.0,  0.4)

# ── Stamina ───────────────────────────────────────────────
func _on_stamina_changed(new_stamina: float):
    stamina_bar.value = new_stamina

    if new_stamina < 20.0:
        stamina_bar.modulate = Color(1.0, 0.3, 0.0)
    else:
        stamina_bar.modulate = Color(0.3, 0.7, 1.0)

# ── Combo ─────────────────────────────────────────────────
func _on_combo_updated(count: int):
    if count == 0:
        combo_hide_timer = 0.6
        return

    combo_label.visible   = true
    combo_label.modulate.a = 1.0
    combo_hide_timer      = 1.8

    match count:
        1: combo_label.text = "HIT!"
        2: combo_label.text = "DOUBLE  HIT!!"
        3: combo_label.text = "★  TRIPLE  HIT  ★"

    # Punch scale tween
    combo_label.scale = Vector2(0.6, 0.6)
    var tween = create_tween()
    tween.set_ease(Tween.EASE_OUT)
    tween.set_trans(Tween.TRANS_BACK)
    tween.tween_property(combo_label, "scale", Vector2(1.0, 1.0), 0.2)

    # Color per hit
    match count:
        1: combo_label.modulate = Color(1.0, 1.0, 1.0)
        2: combo_label.modulate = Color(1.0, 0.8, 0.0)
        3: combo_label.modulate = Color(1.0, 0.3, 0.1)

# ── Boss Health ───────────────────────────────────────────
func _on_boss_health_changed(new_hp: int, max_hp: int):
    var pct = (float(new_hp) / float(max_hp)) * 100.0
    var tween = create_tween()
    tween.tween_property(boss_bar, "value", pct, 0.25)

func _on_boss_phase_changed(new_phase):
    # Bar flashes orange on phase shift
    var tween = create_tween()
    tween.tween_property(boss_bar, "modulate", Color(1.0, 0.4, 0.0), 0.15)
    tween.tween_property(boss_bar, "modulate", Color(1.0, 1.0, 1.0), 0.25)

    match new_phase:
        1: boss_name_label.text = "⚔  ENRAGED  ⚔"
        2: boss_name_label.text = "☠  BERSERKER  ☠"

# ── Floor Label ───────────────────────────────────────────
func update_floor(floor_num: int):
    floor_label.text = "— FLOOR  %d —" % floor_num
    floor_label.modulate.a = 0.0

    var tween = create_tween()
    tween.tween_property(floor_label, "modulate:a", 1.0, 0.4)

# ── Player Died ───────────────────────────────────────────
func _on_player_died():
    var tween = create_tween()
    tween.tween_property(dmg_overlay, "color:a", 0.7, 1.2)