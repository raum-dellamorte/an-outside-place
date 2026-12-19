package raumortis

import rl "vendor:raylib"

// Constants

COMBAT_LOG_W :: 600.0
COMBAT_LOG_H :: 260.0
COMBAT_MENU_W :: 500.0
COMBAT_MENU_H :: 260.0

// new_*

new_combat_log :: proc() -> UiWindow {
  win_w := cast(f32)rl.GetScreenWidth()
  win_h := cast(f32)rl.GetScreenHeight()
  bounds := rl.Rectangle {
    x = win_w - COMBAT_LOG_W - 10.0,
    y = win_h - COMBAT_LOG_H - 10.0,
    width = COMBAT_LOG_W,
    height = COMBAT_LOG_H,
  }
  return UiWindow {
    win_w = win_w,
    win_h = win_h,
    bounds = bounds,
    txt_bounds = rl.Rectangle {
      x = bounds.x + 10.0,
      y = bounds.y + 10.0,
      width = bounds.width - 20.0,
      height = bounds.width -20.0,
    },
  }
}

new_combat_menu :: proc() -> UiWindow {
  win_w := cast(f32)rl.GetScreenWidth()
  win_h := cast(f32)rl.GetScreenHeight()
  bounds := rl.Rectangle {
    x = 10.0,
    y = win_h - COMBAT_MENU_H - 10.0,
    width = COMBAT_MENU_W,
    height = COMBAT_MENU_H,
  }
  return UiWindow {
    win_w = win_w,
    win_h = win_h,
    bounds = bounds,
    txt_bounds = rl.Rectangle {
      x = bounds.x + 10.0,
      y = bounds.y + 10.0,
      width = bounds.width - 20.0,
      height = bounds.width - 20.0,
    },
  }
}

combat_menu :: proc(ctx: ^GameContext) {
  if !ctx.should.wait_for_player { return }
  action_list := ActionList
  ctx := ctx
  player_character := &ctx.world[0]
  switch get_menu_input() {
  case .Up:
    player_character^.menu_selection -= 1
    if player_character.menu_selection < 0 {
      player_character^.menu_selection = len(player_character.action_pool) - 1
    }
  case .Dn:
    player_character^.menu_selection += 1
    if player_character.menu_selection > len(player_character.action_pool) - 1 {
      player_character^.menu_selection = 0
    }
  case .Lt:
  case .Rt:
  case .Select:
    // If the selected thing is an action, add that action
    // to the player's action slots.
    // If it's a submenu, enter the submenu.
    // Temporarily, we can just assign Sword Attack and
    // stop displaying the menu.
    player := &ctx.world[0]
    select_first_target(ctx, player, .Enemy)
    ctx.should.draw_combat_menu = false
    ctx.should.wait_for_player = false
    ctx.studio.combat_selector.display = false
  case .Cancel:
  case .NoOp:
  }
}

update_combat_log_screen_coords :: proc(cl: ^UiWindow) {
  cl.win_w = cast(f32)rl.GetScreenWidth()
  cl.win_h = cast(f32)rl.GetScreenHeight()
  cl.bounds.x = cl.win_w - cl.bounds.width - 10.0
  cl.bounds.y = cl.win_h - cl.bounds.height - 10.0
  cl.txt_bounds.x = cl.bounds.x + 10.0
  cl.txt_bounds.y = cl.bounds.y + 10.0
}

UiWindow :: struct {
  win_w: f32,
  win_h: f32,
  bounds: rl.Rectangle,
  txt_bounds: rl.Rectangle,
}