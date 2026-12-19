package raumortis

import "core:math"
import "base:runtime"
import la "core:math/linalg"
import rl "vendor:raylib"

// constants

ShaderDir :: "res/shaders/"

// make_* 

make_game_context :: proc() -> GameContext {
  world := make_world_env_soa()
  studio := make_studio()
  msg_system := make_msg_system(500, 50, 10)
  combat_log := new_combat_log()
  combat_menu := new_combat_menu()
  combatants := make([dynamic]u32, 0, 50)
  prev_calc_times := [120]f64{0..<120 = 60.0}
  prev_draw_times := [120]f64{0..<120 = 60.0}
  return GameContext{
    world = world,
    studio = studio,
    should = {},
    msg_system = msg_system,
    combat_log = combat_log,
    combat_menu = combat_menu,
    combatants = combatants,
    prev_calc_times = prev_calc_times,
    prev_draw_times = prev_draw_times,
  }
}

make_world_env_soa :: proc() -> (world: WorldEnvSOA) {
  world  = make_soa(WorldEnvSOA, 0, 100)
  return
}

get_world_env_idx :: proc(thing: #soa ^WorldEnvSOA) -> int {
  raw := transmute(runtime.Raw_Soa_Pointer)thing
  return raw.index
}

// delete_*

delete_game_context :: proc(game_context: GameContext) {
  ctx := game_context
  world := ctx.world
  combatants := ctx.combatants
  delete_msg_system(&ctx.msg_system)
  delete_studio(ctx.studio)
  delete(combatants)
  delete_world(world)
}

delete_world :: proc(world: WorldEnvSOA) {
  for &thing in world {
    if thing.action_slots != nil {
      actions := thing.action_slots
      // thing.actions = nil
      delete(actions)
    }
  }
  delete_soa(world)
}

// types and structs

GameContext :: struct {
  world: WorldEnvSOA,
  studio: Studio,
  should: struct {
    draw_combat_log: bool,
    draw_combat_menu: bool,
    wait_for_player: bool,
  },
  msg_system: MsgSystem,
  combat_log: UiWindow,
  combat_menu: UiWindow,
  combatants: [dynamic]u32,
  prev_calc_times: [120]f64,
  calc_time_ptr: int,
  avg_calc_time: f64,
  prev_draw_times: [120]f64,
  draw_time_ptr: int,
  avg_draw_time: f64,
  fps: f64,
  tic_ready: bool,
  tic_counter: u64,
  sin: f32,
  
  // I'm sure there will be other things to keep track of
}

WorldEnvSOA :: #soa[dynamic]WorldEnvEntity

// We want to draw changes in health in the air above the entity
// as billboards, along with an indicator that the entity is
// selected for some action. Since there should only be one thing
// at a time that is selected, perhaps we want to reference the
// position of the selected entity in the GameContext, but we
// still need to attach something to the entities to draw things
// like health, dialog, other stuffs, on multiple entiteis at a
// time... Also, there is area of effect to consider where we may
// have multiple things with a selection indicator... but maybe
// a different indicator than the primary selection indicator?
// The entire world has to be gone through if we only put selection
// in WorldEnvEntity, whereas GameContext can house things that
// require less work. If we can keep only a reasonable number of
// things in the current world, it could be negligable to just
// do the ECS thing... Cross that bridge when we get to it?
// GameContext needs to house kinds of billboards, entities
// should store which ones are active upon them and values
// like text that should be drawn and duration.
WorldEnvEntity :: struct {
  name: string `json:"name"`,
  model_name: string `json:"model_name"`,
  model: ^rl.Model,
  is_cam_target: bool `json:"is_cam_target"`,
  is_player: bool `json:"is_player"`,
  is_mob: bool `json:"is_mob"`,
  is_object: bool `json:"is_object"`,
  is_platform: bool `json:"is_platform"`,
  is_alive: bool `json:"is_alive"`,
  action_is_blocking: ActionIdx `json:"action_is_blocking"`,
  color: rl.Color `json:"color"`,
  pos: rl.Vector3 `json:"pos"`,
  rot: rl.Quaternion `json:"rot"`,
  y_rot: f32 `json:"y_rot"`,
  prev_pos: rl.Vector3 `json:"prev_pos"`,
  health: u32 `json:"health"`,
  team: u32 `json:"team"`, 
  action_slots: ActionTrackers `json:"action_slots"`,
  action_pool: ActionPool `json:"action_pool"`,
  menu_selection: int,
  max_action_slots: u32 `json:"max_action_slots"`,
  current_target: u32 `json:"current_target"`,
  shader_opacity: f32,
}

TargetType :: enum {
  All, Enemy, Team,
}
