extends CanvasLayer

# ── All virtual button nodes ──────────────────────────────
@onready var btn_left   = $LeftSide/BtnLeft
@onready var btn_right  = $LeftSide/BtnRight
@onready var btn_jump   = $RightSide/BtnJump
@onready var btn_attack = $RightSide/BtnAttack
@onready var btn_block  = $RightSide/BtnBlock

# ── Button sizes & positions (landscape 1280×720) ─────────
const BTN_SIZE      = Vector2(110, 110)
const BTN_JUMP_SIZE = Vector2(100, 100)
const MARGIN        = 30.0
const BOTTOM_OFFSET = 40.0

# ── Ready ─────────────────────────────────────────────────
func _ready():
    _setup_buttons()
    _connect_all()

    # Hide on desktop, show on Android/iOS
    if OS.get_name() in ["Android", "iOS"]:
        visible = true
    else:
        visible = false

# ── Button Layout Setup ───────────────────────────────────
func _setup_buttons():
    var screen = get_viewport().get_visible_rect().size

    # ── Left Side: D-Pad ──────────────────────────────────
    # LEFT arrow button
    btn_left.custom_minimum_size = BTN_SIZE
    btn_left.position = Vector2(
        MARGIN,
        screen.y - BTN_SIZE.y - BOTTOM_OFFSET
    )

    # RIGHT arrow button
    btn_right.custom_minimum_size = BTN_SIZE
    btn_right.position = Vector2(
        MARGIN + BTN_SIZE.x + 20,
        screen.y - BTN_SIZE.y - BOTTOM_OFFSET
    )

    # ── Right Side: Action Buttons ────────────────────────
    # ATTACK (bottom-right primary)
    btn_attack.custom_minimum_size = BTN_SIZE
    btn_attack.position = Vector2(
        screen.x - BTN_SIZE.x - MARGIN,
        screen.y - BTN_SIZE.y - BOTTOM_OFFSET
    )

    # JUMP (above attack)
    btn_jump.custom_minimum_size = BTN_JUMP_SIZE
    btn_jump.position = Vector2(
        screen.x - BTN_JUMP_SIZE.x - MARGIN - BTN_SIZE.x - 20,
        screen.y - BTN_JUMP_SIZE.y - BOTTOM_OFFSET
    )

    # BLOCK (above jump)
    btn_block.custom_minimum_size = BTN_SIZE
    btn_block.position = Vector2(
        screen.x - BTN_SIZE.x - MARGIN,
        screen.y - BTN_SIZE.y * 2 - BOTTOM_OFFSET - 20
    )

# ── Connect Buttons → Input Actions ──────────────────────
func _connect_all():
    # Hold buttons
    btn_left.button_down.connect(func():  _press("move_left"))
    btn_left.button_up.connect(func():    _release("move_left"))

    btn_right.button_down.connect(func(): _press("move_right"))
    btn_right.button_up.connect(func():   _release("move_right"))

    btn_block.button_down.connect(func(): _press("block"))
    btn_block.button_up.connect(func():   _release("block"))

    # Tap buttons
    btn_jump.button_down.connect(func():  _press("jump"))
    btn_jump.button_up.connect(func():    _release("jump"))

    btn_attack.pressed.connect(func():    _fire_once("attack"))

# ── Input Event Helpers ───────────────────────────────────
func _press(action: String):
    var ev     = InputEventAction.new()
    ev.action  = action
    ev.pressed = true
    Input.parse_input_event(ev)

func _release(action: String):
    var ev     = InputEventAction.new()
    ev.action  = action
    ev.pressed = false
    Input.parse_input_event(ev)

func _fire_once(action: String):
    _press(action)
    await get_tree().process_frame
    _release(action)