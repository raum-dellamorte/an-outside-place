package raumortis

make_action_tracker_list :: proc(len := 0, cap := 6) -> [dynamic]ActionTracker {
  out := make([dynamic]ActionTracker,len,cap)
  return out
}

make_action_pool_list :: proc(len := 0, cap := 6) -> [dynamic]ActionIdx {
  out := make([dynamic]ActionIdx,len,cap)
  return out
}

make_action_tracker_list_from_slice :: proc(action_trackers: []ActionTracker) -> [dynamic]ActionTracker {
  out := make_action_tracker_list()
  for at in action_trackers {
    append(&out, at)
  }
  return out
}

ActionIdx :: enum u32 {
  None,
  SwordAttack,
  SheildBash,
  Bite,
  Claw,
  Cure,
  Stun,
}

ActionList :: [ActionIdx]ActionUnit {
  .None = {
    name = "No Action",
  },
  .SwordAttack = {
    name = "Sword Attack",
    prep = 3, perform = 2, cool = 2,
    action = { action_type = .PhysicalDamage, base_unit = 12, }
  },
  .SheildBash = {
    name = "Sheild Bash",
    prep = 2, perform = 1, cool = 5,
    action = { action_type = .PhysicalDamage, base_unit = 5, side_effect = { kind = .Stun, desc = "Chance to apply Stun" },},
  },
  .Bite = {
    name = "Bite",
    prep = 5, perform = 3, cool = 8,
    action = { action_type = .PhysicalDamage, base_unit = 15, }
  },
  .Claw = {
    name = "Claw",
    prep = 2, perform = 1, cool = 5,
    action = { action_type = .PhysicalDamage, base_unit = 3, }
  },
  .Cure = {
    name = "Cast Cure",
    prep = 5, perform = 4, cool = 10,
    action = { action_type = .Heal, base_unit = 20, }
  },
  .Stun = {
    name = "Stunned",
    blocking_cool = 10,
  },
}

// SideEffectList :: [?]SideEffect {}

// helpers

// Structs and enums

ActionTrackers :: [dynamic]ActionTracker
ActionPool :: [dynamic]ActionIdx

ActionTypeEnum :: enum {
  PhysicalDamage,
  MagicalDamage,
  Heal,
}

SideEffectEnum :: enum {
  None,
  Stun,
  Poison,
  Slow,         // Increase 
  DoubleVision, // Cut chance to hit in half
  Blind,        // 10% chance to hit?
}

SideEffect :: struct {
  kind: SideEffectEnum,
  desc: string,
  action_idx: ActionIdx,
}

ActionEffect :: struct {
  action_type: ActionTypeEnum,
  base_unit: u32,
  side_effect: SideEffect,
}

ActionTracker :: struct {
  idx: ActionIdx,
  focus: u32,
  timer: ActionTimer,
}

ActionUnit :: struct {
  name: string,
  prep: u32,
  blocking_prep: u32,
  perform: u32, // Perform should be an enum with either doing simple damage or a set of instructions, or maybe even a proc???
  blocking_cool: u32,
  cool: u32,
  immediate_cast: bool, // do I need this?
  max_dist: f32,
  action: ActionEffect,
}

ActionStage :: enum {
  Prep,
  BlockingPrep,
  Perform,
  BlockingCooldown,
  Cooldown,
  Complete,
}

ActionTimer :: struct {
  seconds: u32,
  stage: ActionStage,
}


