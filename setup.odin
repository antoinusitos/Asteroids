package game

import rl "vendor:raylib"
import "core:math"

entity_create :: proc(kind: Entity_Kind) -> ^Entity {
	new_index : int = -1
	new_entity: ^Entity = nil
	for &entity, index in game_state.entities {
		if !entity.allocated {
			new_entity = &entity
			new_index = int(index)
			break
		}
	}
	if new_index == -1 {
		log_error("out of entities, probably just double the MAX_ENTITIES")
		return nil
	}

	game_state.entity_top_count += 1
	
	// then set it up
	new_entity.allocated = true

	game_state.entity_id_gen += 1
	new_entity.handle.id = game_state.entity_id_gen
	new_entity.handle.index = u64(new_index)

	switch kind {
		case .nil: break
		case .player: setup_player(new_entity)
		case .asteroid: setup_asteroid(new_entity)
		case .bullet: setup_bullet(new_entity)
		case .black_hole: setup_black_hole(new_entity)
	}

	return new_entity
}

entity_destroy :: proc(entity: ^Entity) {
	entity^ = {} // it's really that simple
}

default_draw_based_on_entity_data :: proc(entity: ^Entity) {
	//rl.DrawTextureV(entity.sprite, entity.position, entity.color)
	rl.DrawTexturePro(entity.sprite,
					 {0, 0, f32(entity.sprite.width), f32(entity.sprite.height)}, 
					 {entity.position.x, entity.position.y, f32(entity.sprite.width), f32(entity.sprite.height)}, 
					 {f32(entity.sprite.width) / 2, f32(entity.sprite.height) / 2}, 
					 entity.rotation, 
					 entity.color)
	//rl.DrawRectangle(i32(drawPos.x), i32(drawPos.y), i32(entity.sprite_size), i32(entity.sprite_size), entity.color)
}
 
setup_player :: proc(entity: ^Entity) {
	entity.kind = .player
	entity.collision_size = 37
	entity.color = rl.WHITE
	entity.speed = 3
	entity.rotation_speed = 220
	entity.acceleration = 100
	entity.friction = 0.94
	entity.max_speed = 400
	entity.can_shoot = true
	entity.fire_rate = 0.1

	entity.update = proc(entity: ^Entity, delta_time : f32) {
		if rl.IsKeyDown(rl.KeyboardKey.D) {
			entity.rotation += delta_time * entity.rotation_speed
		}
		else if rl.IsKeyDown(rl.KeyboardKey.A) {
			entity.rotation -= delta_time * entity.rotation_speed
		}

		if rl.IsKeyDown(rl.KeyboardKey.LEFT_SHIFT) {
			entity.boost = 1.5
		}
		else {
			entity.boost = 1
		}

		angle_rad := (entity.rotation - 90) * math.RAD_PER_DEG

		entity.forward = {math.cos_f32(angle_rad), math.sin_f32(angle_rad)}

		if rl.IsKeyDown(rl.KeyboardKey.W) {
			entity.velocity.x += entity.forward.x * entity.acceleration * entity.boost * delta_time
			entity.velocity.y += entity.forward.y * entity.acceleration * entity.boost * delta_time
		}

		friction_per_frame := math.pow_f32(entity.friction, delta_time)

		entity.velocity.x *= friction_per_frame
    	entity.velocity.y *= friction_per_frame

    	entity.speed = math.sqrt_f32(entity.velocity.x * entity.velocity.x + entity.velocity.y * entity.velocity.y);

	    if (entity.speed > entity.max_speed) {
	        scale : f32 = entity.max_speed / entity.speed
	        entity.velocity.x *= scale;
	        entity.velocity.y *= scale;
	    }

	    entity.position.x += entity.velocity.x * delta_time
	    entity.position.y += entity.velocity.y * delta_time

	    if rl.IsKeyDown(rl.KeyboardKey.SPACE) && entity.can_shoot {
	        e := entity_create(.bullet)
	        e.position = entity.position
	        e.rotation = entity.rotation
	        e.sprite = bullet_sprite
	        e.velocity = entity.forward * 800
	        entity.can_shoot = false
	    }
	    else if (!entity.can_shoot) {
			entity.current_fire_rate += delta_time
			if entity.current_fire_rate >= entity.fire_rate {
				entity.current_fire_rate = 0
				entity.can_shoot = true
			}	    	
	    }
	}
	entity.on_trigger_enter = proc(self : ^Entity, entity_touching: ^Entity) {
	}
	entity.draw = proc(entity: ^Entity) {
		default_draw_based_on_entity_data(entity)
	}
}

setup_asteroid :: proc(entity: ^Entity) {
	entity.kind = .asteroid
	entity.collision_size = 21
	entity.color = rl.BROWN
	entity.speed = 3
	entity.rotation_speed = 220
	entity.acceleration = 600
	entity.friction = 0.94
	entity.max_speed = 700

	entity.update = proc(entity: ^Entity, delta_time : f32) {
		entity.position.x += entity.velocity.x * delta_time
	    entity.position.y += entity.velocity.y * delta_time
	}
	entity.on_trigger_enter = proc(self : ^Entity, entity_touching: ^Entity) {
	}
	entity.draw = proc(entity: ^Entity) {
		//default_draw_based_on_entity_data(entity)
		rl.DrawCircle(i32(entity.position.x), i32(entity.position.y), entity.size / 2, entity.color)
	}
}

setup_bullet :: proc(entity: ^Entity) {
	entity.kind = .bullet
	entity.collision_size = 21
	entity.color = rl.WHITE
	entity.life_time = 2

	entity.update = proc(entity: ^Entity, delta_time : f32) {
	    entity.position.x += entity.velocity.x * delta_time
	    entity.position.y += entity.velocity.y * delta_time

	    entity.current_life_time += delta_time
	    if entity.current_life_time >= entity.life_time {
	    	entity_destroy(entity)
	    }

	    for &e in game_state.entities {
	    	if !e.allocated {
            	continue 
        	}

        	if e.kind == .asteroid {
	            if collide(entity, &e) == 2 {
	                entity_destroy(&e)
	                entity_destroy(entity)
	            }
	        }
	    }
	}
	entity.on_trigger_enter = proc(self : ^Entity, entity_touching: ^Entity) {
	}
	entity.draw = proc(entity: ^Entity) {
		default_draw_based_on_entity_data(entity)
	}
}

setup_black_hole :: proc(entity: ^Entity) {
	entity.kind = .black_hole
	entity.collision_size = 750
	entity.color = rl.PURPLE
	entity.attraction_force = 300

	entity.update = proc(entity: ^Entity, delta_time : f32) {
	    for &e in entity.cell.entities {
			if !e.allocated || e == entity {
				continue
			}

			if distance(e.position, entity.position) < math.pow(entity.size / 2, 2)  {
				if e.kind == .player {
					e.position = game_state.start_point
					e.velocity = rl.Vector2(0)
				}
				else {
					entity_destroy(e)
				}
			}
			else if distance(e.position, entity.position) < math.pow(entity.attraction_size / 2, 2) {
				dir : rl.Vector2 = entity.position - e.position
				dir = rl.Vector2Normalize(dir)
				e.velocity += dir * entity.attraction_force * delta_time
			}
		}
	}
	entity.on_trigger_enter = proc(self : ^Entity, entity_touching: ^Entity) {
	}
	entity.draw = proc(entity: ^Entity) {
		rl.DrawCircle(i32(entity.position.x), i32(entity.position.y), entity.size / 2, entity.color)
		col := entity.color
		col.a = 100
		rl.DrawCircle(i32(entity.position.x), i32(entity.position.y), entity.attraction_size / 2, col)
	}
}