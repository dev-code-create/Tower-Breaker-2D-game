extends CanvasLayer

# ── Virtual Touch Controls for Android ───────────────────
# Emits Godot Input actions so Player.gd needs zero changes

var left_held   = false
var right_held  = false
var jump_held   = false
var block_held  = false

var left_touch_id   = -1
var right_touch_id  = -1
var jump_touch_id   = -1
var block_touch_id  = -1

@onready var btn_left   = $BtnLeft
@onready var btn_right  = $BtnRight
@onready var btn_jump   = $BtnJump
@onready var btn_attack = $BtnAttack
@onready var btn_block  = $BtnBlock

# ── Ready ─────────────────────────────────────────────────
func _ready():
    # Connect all button signals
    btn_left.button_down.connect(func(): _press("move_left"))
    btn_left.button_up.connect(func():   _release("move_left"))

    btn_right.button_down.connect(func(): _press("move_right"))
    btn_right.button_up.connect(func():   _release("move_right"))

    btn_jump.button_down.connect(func():  _press("jump"))
    btn_jump.button_up.connect(func():    _release("jump"))

    btn_attack.button_down.connect(func(): _fire_once("attack"))

    btn_block.button_down.connect(func(): _press("block"))
    btn_block.button_up.connect(func():   _release("block"))

# ── Simulate Input Actions ────────────────────────────────
func _press(action: String):
    var ev       = InputEventAction.new()
    ev.action    = action
    ev.pressed   = true
    Input.parse_input_event(ev)

func _release(action: String):
    var ev       = InputEventAction.new()
    ev.action    = action
    ev.pressed   = false
    Input.parse_input_event(ev)

func _fire_once(action: String):
    # Press then release next frame (for just_pressed detection)
    _press(action)
    await get_tree().process_frame
    _release(action)

# ── Show / Hide Controls ──────────────────────────────────
func show_controls():
    visible = true

func hide_controls():
    visible = false