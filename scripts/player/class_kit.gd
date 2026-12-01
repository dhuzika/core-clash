class_name ClassKit
extends Node2D
## Base for class-only mechanics (ArcherKit, MageKit). Player calls these hooks;
## each kit overrides what it needs. Defaults do nothing.

var p: Player
var mounted := false   # only the archer rides


func speed_mult() -> float: return 1.0
func dodge_bonus() -> float: return 0.0
func trap_immune() -> bool: return false
func can_shoot_moving() -> bool: return false
func arrow_speed_mult() -> float: return 1.0
func filter_damage(amount: float, _attacker: Creature, _melee: bool) -> float: return amount
func basic_mult(_t: Creature) -> float: return 1.0
func crit_bonus() -> float: return 0.0
func on_basic_hit(_t: Creature, _crit: bool) -> void: pass
func on_move_skill(_from: Vector2) -> void: pass
func ultimate(_id: String, _m: Vector2, _dir: Vector2) -> bool: return false
func toggle_mount() -> void: pass
func jump(_m: Vector2) -> void: pass
func try_blink(_m: Vector2) -> bool: return false
func dismount() -> void: pass
func active_buffs() -> Array: return []   # running ultimates for the HUD: [icon id, text, seconds left]
# mage-era hooks
func damage_mult() -> float: return 1.0                       # all your damage
func class_mult(_cls: String, _skill: bool) -> float: return 1.0   # one skill / weapon class
func target_mult(_e: Creature) -> float: return 1.0           # vs this target
func atk_speed_mult() -> float: return 1.0
func reach_bonus() -> float: return 0.0
func max_hp_bonus() -> float: return 0.0
func defense_bonus() -> float: return 0.0
func cd_tick_mult() -> float: return 1.0
func cd_mult() -> float: return 1.0
func dot_mult() -> float: return 1.0
func basic_pierce() -> bool: return false
func adjust_skill(_id: String, d: Dictionary) -> Dictionary: return d
func on_skill_cast(_id: String, _aim: Vector2) -> void: pass
func on_skill_hit(_e: Creature, _d: Dictionary) -> void: pass
func on_kill(_e: Enemy) -> void: pass
func prevent_death() -> bool: return false
func after_damaged() -> void: pass
func frozen() -> bool: return false   # stasis: can't act, can't be hurt
# alien-era hooks
func status_mult(_n: String) -> float: return 1.0   # stun / root / slow length (0 = immune)
func melee_reach_bonus() -> float: return 0.0
func dodge_cap() -> float: return 0.6
func on_dodge() -> void: pass
func summon_mult() -> float: return 1.0   # drones / turrets / undead damage
# human-era hooks (guns)
func extra_pellets() -> int: return 0      # shotguns
func shot_mult() -> int: return 1          # every basic shot fires this many times
func spin_mult() -> float: return 1.0      # minigun spin-up speed
func basic_bounce() -> bool: return false
func kit_skill(_id: String, _d: Dictionary, _aim: Vector2) -> bool: return false   # skills of kind "kit"
func machine_attack(_t: Creature, _mult: float) -> bool: return false   # the engineer's machine attacks instead of you
