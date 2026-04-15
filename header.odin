package game

import rl "vendor:raylib"
import "core:fmt"

Game_State :: struct {
	want_to_quit : bool,
	initialized: bool,
	entities: [MAX_ENTITIES]Entity,
	entity_id_gen: u64,
	entity_top_count: u64,
	world_name: string,
	player_handle: Entity_Handle,

	asteroid : [dynamic]^Entity,
	cells : [dynamic]Cell,
	current_cell : ^Cell,

	black_hole : ^Entity,
	start_point : rl.Vector2

}

Entity :: struct {
	allocated: bool,
	handle: Entity_Handle,
	kind: Entity_Kind,

	position : rl.Vector2,
	rotation : f32,
	rotation_speed : f32,
	sprite_size: f32,
	velocity : rl.Vector2,
	sprite : rl.Texture2D,
	speed : f32,
	collision_size: f32,
	is_trigger : bool,
	color : rl.Color,
	acceleration : f32,
	friction : f32,
	max_speed : f32,
	boost : f32,
	forward : rl.Vector2,
	cell : ^Cell,

	//shoot
	fire_rate : f32,
	current_fire_rate : f32,
	can_shoot : bool,

	//bullet
	life_time : f32,
	current_life_time : f32,

	//blackhole
	size : f32, 
	attraction_size : f32,
	attraction_force : f32,

	update : proc(^Entity, f32),
	on_trigger_enter : proc(self : ^Entity, entity_touching: ^Entity),
	draw: proc(^Entity),
}

Entity_Handle :: struct {
	index: u64,
	id: u64,
}

Entity_Kind :: enum {
	nil,
	player,
	asteroid,
	bullet,
	black_hole,
}

Camera_Custom :: struct {
	position : rl.Vector2,
	target : rl.Vector2,
}

Map_Layer :: struct {
	data : []int,
    height : int,
    id : int,
    name : string,
    opacity : int,
    type : string,
    visible : bool,
    width : int,
    x : int,
    y : int
}

Tile_Set :: struct {
    firstgid : int,
    source : string
}

Map_Info :: struct {
	compressionlevel : int,
	height : int,
    infinite : bool,
    layers : []Map_Layer,
    nextlayerid : int,
    nextobjectid : int,
    orientation : string,
    renderorder : string,
    tiledversion : string,
    tileheight : int,
    tilesets : []Tile_Set,
    tilewidth : int,
    type : string,
    version : string,
    width : int
}

Cell :: struct {
	cell_x : int,
	cell_y : int,
	entities : [dynamic]^Entity
}

log_error :: fmt.println

game_state: Game_State

camera : rl.Camera2D

player : ^Entity
player_sprite : rl.Texture2D

cam : Camera_Custom

asteroid_sprite : rl.Texture2D
bullet_sprite : rl.Texture2D