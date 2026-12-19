package raumortis

import str "core:strings"
import rl "vendor:raylib"
import "core:math"
import la "core:math/linalg"
import "core:strings"
import "core:os"

Vec3X :: [3]f32{1,0,0}
Vec3Y :: [3]f32{0,1,0}
Vec3Z :: [3]f32{0,0,1}

make_studio :: proc() -> Studio { // maybe take a Config struct? and an alloc?
  // Camera
  camera := rl.Camera3D {
    position   = [3]f32{0, 2, 4},
    target     = [3]f32{0, 0, 0},
    up         = [3]f32{0, 1, 0},
    fovy       = 90.0,
    projection = rl.CameraProjection.PERSPECTIVE,
  }
  // Shaders
  shaders := make_shaders_map()
  load_shader_set(
    &shaders,
    "instanced",
    {
      {SLI.MATRIX_MVP, "mvp"},
      {SLI.MATRIX_MODEL, "instance"},
      {SLI.MATRIX_VIEW, "view"},
      {SLI.MATRIX_PROJECTION, "projection"},
    },
    {"yOffset"},
  )
  load_shader_set(
    &shaders,
    "model_opacity",
    nil,
    {"opacity"}
  )
  
  // // Material Assignments
  // instanced_assign := MatAssign{2, {"cube-color-atlas"}, 1, 0.0}
  
  // // Fix Cube Materials
  // cube_mat_helper := gen_materials(
  //   {instanced_assign, },// it seems you must keep the vars you point to
  //   shaders,                           // in scope. makes sense
  //   &textures,
  //   {},
  // )
  
  // cube.materials = cube_mat_helper.pointer
  models := make(map[string]rl.Model)
  textures := gen_textures_map()
  billboards := make([dynamic]Billboard, 0, 50)
  combat_selector := CombatSelector {}
  if tex, ok := textures["pixel-arrow-down"]; ok {
    combat_selector.tex = tex
  } else {
    println("Failed to get texture")
  }
  return Studio {
    camera  = camera,
    shaders = shaders,
    models = models,
    textures = textures,
    billboards = billboards,
    combat_selector = combat_selector,
    follow_drift = 12.0,
    pan_drift = 18.0,
    cam_above = 1.5,
    cam_behind = 3.5,
  }
}

make_shaders_map :: proc() -> map[string]ShaderSet {
  out := make(map[string]ShaderSet)
  return out
}

// load_*

load_models :: proc(ctx: ^GameContext) {
  model_list := [?][2]string{{"res/models/skeleton_game_piece.glb", "skelpc"}}
  quarter_rt := la.quaternion_angle_axis(
    -math.TAU / 4.0,
    [3]f32{0,1,0},
  )
  for &model_file in model_list {
    model := rl.LoadModel(str.clone_to_cstring(model_file[0]))
    model.transform = rl.QuaternionToMatrix(quaternion128(1) * quarter_rt)
    ctx^.studio.models[model_file[1]] = model
  }
  for &entity in ctx.world {
    entity.model = &ctx.studio.models[entity.model_name]
    entity.rot = la.quaternion_angle_axis(entity.y_rot * f32(math.TAU),[3]f32{0,1,0})
  }
}

load_shader_set :: proc(shaders: ^map[string]ShaderSet, name: string, default_values : []struct{id: SLI, name: cstring} = nil, extra_values : []string = nil) {
  _vert := []string { ShaderDir, name, ".vs"}
  vert := cat_to_cstr(_vert)
  if !os.exists(cast(string)vert) {
    vert = nil
  }
  _frag := []string { ShaderDir, name, ".fs"}
  frag := cat_to_cstr(_frag)
  if !os.exists(cast(string)frag) {
    frag = nil
  }
  if vert == nil && frag == nil {
    return
  }
  shader := rl.LoadShader(vert, frag)
  for valset in default_values {
    shader.locs[valset.id] = cast(i32)rl.GetShaderLocation(shader, valset.name)
  }
  locs := make([dynamic]ShaderLoc, 0, 10)
  if len(extra_values) > 0 {
    for value in extra_values {
      val := strings.clone_to_cstring(value)
      loc := rl.GetShaderLocation(shader, val)
      append(&locs,{value, loc})
    }
  }
  shaders[name] = ShaderSet {
    name = name,
    shader = shader,
    locs = locs,
  }
}

// draw_*

draw_world :: proc(ctx: ^GameContext) {
  shader := &ctx.studio.shaders["model_opacity"]
  for &thing in ctx.world {
    // rl.DrawCubeV(thing.pos, {f32(1), f32(1), f32(1)}, thing.color)
    transform := rl.Matrix(la.matrix4_from_trs(
      thing.pos, thing.rot, [3]f32{1,1,1},
    )) * thing.model^.transform
    for sloc in shader.locs {
      if sloc.name == "opacity" {
        opacity := thing.shader_opacity
        rl.SetShaderValue(shader.shader,sloc.loc,&opacity,rl.ShaderUniformDataType.FLOAT)
      }
    }
    for i in 0..<thing.model.meshCount {
      rl.DrawMesh(
        thing.model.meshes[i],
        thing.model.materials[thing.model.meshMaterial[i]],
        transform,
      )
    }
  }
}

draw_gui :: proc(ctx: ^GameContext) {
  // Health and FPS and other garbage for the player to read
  rl.DrawText(rl.TextFormat("FPS: % 6.02f", ctx.fps), 50, 50, 20, rl.RED)
  // player := &ctx.world[get_active_player(ctx)]
  draw_combat_log(ctx)
  draw_combat_menu(ctx)
}

draw_billboards :: proc(ctx: ^GameContext) {
  for &board in ctx.studio.billboards {
    if tex, ok := ctx.studio.textures[board.tex_str]; ok {
      rect := rl.Rectangle { 0,0,f32(tex.width),f32(tex.height) }
      rl.DrawBillboardRec(
        ctx.studio.camera,
        tex,
        rect,
        board.pos,
        [2]f32{0.25,0.25},
        rl.WHITE,
      )
    }
  }
  csel := &ctx.studio.combat_selector
  if csel.display { // && csel.tex != {} { // We can just assume that it's set up if display is true... unless the texture failed to load...
    tex := csel.tex
    rect := rl.Rectangle { 0,0,f32(tex.width),f32(tex.height) }
    pos := csel.pos
    pos.y += ctx.sin * 0.1
    rl.DrawBillboardRec(
      ctx.studio.camera,
      tex,
      rect,
      pos,
      [2]f32{0.25,0.25},
      rl.WHITE,
    )
  }
}

draw_combat_log :: proc(ctx: ^GameContext) {
  if !ctx.should.draw_combat_log { return }
  cl : ^UiWindow = &ctx.combat_log
  rl.DrawRectangleRounded(cl.bounds, .15, 5, { 100, 100, 100, 190 } )
  // Odin is `for value, index in array ...` and not index, value
  for line, i in msg_page_lines(&ctx.msg_system) {
    txt := msg_read_line(&ctx.msg_system, line)
    txt_y := i32(cl.txt_bounds.y) + (cast(i32)i * 25)
    rl.DrawText(rl.TextFormat("%s", txt), i32(cl.txt_bounds.x), txt_y, 20, rl.WHITE)
  }
}

draw_combat_menu :: proc(ctx: ^GameContext) {
  if !ctx.should.draw_combat_menu { return }
  cm: ^UiWindow = &ctx.combat_menu
  rl.DrawRectangleRounded(cm.bounds, .15, 5, { 100, 100, 100, 190 } )
  // 
  action_list := ActionList
  player_character := ctx.world[0]
  for action_idx, i in player_character.action_pool {
    if i == player_character.menu_selection {
      rl.DrawRectangleRounded(rl.Rectangle {
        x = cm.bounds.x + 5,
        y = cm.bounds.y + 6 + (cast(f32)i * 25),
        width = cm.bounds.width - 10,
        height = 28,
      }, .45, 10, { 150, 0, 80, 190 } )
    }
    txt := action_list[action_idx].name
    txt_y := i32(cm.txt_bounds.y) + (cast(i32)i * 25)
    rl.DrawText(rl.TextFormat("%s", txt), i32(cm.txt_bounds.x), txt_y, 20, rl.PURPLE)
  }
}

// cam helpers

cam_follow_world_target :: proc(ctx: ^GameContext) {
  target : #soa ^WorldEnvSOA
  for &thing in ctx.world {
    if thing.is_cam_target {
      target = &thing
    }
  }
  if target != nil {
    orbit_cam_target(ctx, target)
  }
}

orbit_cam_target :: proc(ctx: ^GameContext, target: #soa ^WorldEnvSOA) {
  cam_target := &ctx.studio.camera.target
  cam_target^ = target.pos
  orbit_center := target.pos + Vec3Y * ctx.studio.cam_above
  target_cam_pos := calc_cam_pos(target.pos, target.rot, ctx.studio.cam_above, ctx.studio.cam_behind)
  current_offset := ctx.studio.camera.position - orbit_center
  desired_offset := target_cam_pos - orbit_center
  current_horizontal := [2]f32{current_offset.x, current_offset.z}
  desired_horizontal := [2]f32{desired_offset.x, desired_offset.z}
  desired_radius := ctx.studio.cam_behind
  current_radius := la.length(current_horizontal)
  current_angle := current_radius > 0.001 \
    ? math.atan2(current_horizontal.y,current_horizontal.x) \
    : math.atan2(desired_horizontal.y,desired_horizontal.x)
  desired_angle := math.atan2(desired_horizontal.y,desired_horizontal.x)
  t : f32 = la.smootherstep(cast(f32)0,1,(1.0/60.0) * ctx.studio.follow_drift)
  t = current_radius < ctx.studio.cam_behind ? t * 2.0 : t
  angle_delta := math.angle_diff(current_angle, desired_angle)
  new_angle := current_angle + angle_delta * t;
  // If the camera has gotten too close to the target, 
  // push it back toward the desired orbit radius
  new_radius := math.lerp(current_radius,desired_radius, t)
  new_y := math.lerp(ctx.studio.camera.position.y,target_cam_pos.y, t)
  cam_pos := &ctx.studio.camera.position
  cam_pos^ = {
    orbit_center.x + math.cos(new_angle) * new_radius,
    new_y,
    orbit_center.z + math.sin(new_angle) * new_radius,
  }
}

calc_cam_pos :: proc(
  look_at_pos: [3]f32,
  look_at_rot: quaternion128,
  above: f32,
  behind: f32,
) -> [3]f32 {
  behind_vec := la.quaternion128_mul_vector3(look_at_rot,Vec3Z)
  return look_at_pos + behind_vec * behind + Vec3Y * above
}

get_cam_target :: proc(ctx: ^GameContext) -> int {
  for thing, i in ctx.world {
    if thing.is_cam_target {
      return i
    }
  }
  return -1 // fixme: this should probably return an error
}

// delete_*
delete_studio :: proc(studio: Studio) {
	_studio := studio
	shaders := _studio.shaders
  models := _studio.models
  textures := _studio.textures
  billboards := _studio.billboards
	delete_shaders(shaders)
  delete_models(models)
  delete_textures(textures)
  delete(billboards)
	// delete_mat_helper(mat_helper)
}

delete_shaders :: proc(shaders: map[string]ShaderSet) {
  _shaders := shaders
  for k,_ in _shaders {
    _,set := delete_key(&_shaders,k)
    rl.UnloadShader(set.shader)
    delete(set.locs)
  }
  delete(_shaders)
}

delete_models :: proc(models: map[string]rl.Model) {
  _models := models
  for _,model in _models {
    rl.UnloadModel(model)
  }
}

delete_textures :: proc(textures: map[string]rl.Texture) {
  _textures := textures
  for _,tex in _textures {
    rl.UnloadTexture(tex)
  }
}

// structs
Studio :: struct {
  camera: rl.Camera3D,
  shaders: map[string]ShaderSet,
  models: map[string]rl.Model,
  textures: map[string]rl.Texture,
  billboards: [dynamic]Billboard,
  combat_selector: CombatSelector,
  follow_drift: f32,
  pan_drift: f32,
  cam_above: f32,
  cam_behind: f32,
}

CombatSelector :: struct {
  pos: [3]f32,
  display: bool,
  tex: rl.Texture,
}

Billboard :: struct {
  pos: [3]f32,
  tex_str: string, 
}

ShaderSet :: struct {
  name: string,
  shader: rl.Shader,
  locs: [dynamic]ShaderLoc,
}

ShaderLoc :: struct {
  name: string,
  loc: i32,
}
