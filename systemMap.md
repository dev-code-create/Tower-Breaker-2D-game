FloorManager
    └── on enemy_died
            └── PickupSpawner.try_spawn(pos, floor)
                    └── rolls DROP_TABLE
                    └── spawns Pickup.tscn at pos

Pickup (Area2D)
    └── bobs up/down (_process)
    └── on player enters
            ├── HEALTH    → player.heal(25)
            ├── STAMINA   → player.stamina += 40
            └── SCORE_ORB → GameManager.add_score(250)
            └── shows floating pop label
            └── shrinks + fades → queue_free()

HUD (CanvasLayer)
    ├── listens to player signals
    │       ├── health_changed  → bar tween + color shift + dmg overlay
    │       ├── stamina_changed → bar + color warning
    │       ├── combo_updated   → punch scale + color per hit count
    │       └── player_died     → red screen fade
    └── listens to boss signals
            ├── health_changed    → boss bar tween
            └── phase_changed     → bar flash + name update

MainMenu.tscn
    └── BtnPlay pressed
            └── GameManager.reset()
            └── change_scene → Main.tscn
                    ├── FloorManager (spawns floors + enemies)
                    ├── HUD (health, stamina, combo, boss bar)
                    └── TouchButtons (Android controls)

                    When player.hp == 0:
                        └── player_died signal
                        └── GameManager.trigger_game_over()
                        └── change_scene → GameOver.tscn

GameOver.tscn
    ├── BtnRetry → GameManager.reset() → Main.tscn
    └── BtnMenu  → GameManager.reset() → MainMenu.tscn

GameManager (Autoload — persists across all scenes)
    └── holds: score, floor, kills, high_score
    └── save() / load_data() → user://save_data.cfg