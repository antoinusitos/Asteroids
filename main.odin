package game

import "."
import "core:log"
import "core:slice"
import "core:math"
import "core:math/rand"
import "core:fmt"
import rl "vendor:raylib"
import "core:strings"
import "core:strconv"

main :: proc() {
	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "Asteroids")
	//rl.ToggleBorderlessWindowed()

	camera = rl.Camera2D {
        offset = {WINDOW_WIDTH / 2, WINDOW_HEIGHT / 2},
	    target = cam.position,
	    rotation = 0,
	    zoom = 1
	}

    cam.position = {0, 0} //{WINDOW_WIDTH / 2, WINDOW_HEIGHT / 2}

    CAMERA_DEATH_ZONE_WIDTH = WINDOW_WIDTH * 0.3
    CAMERA_DEATH_ZONE_HEIGHT = WINDOW_HEIGHT * 0.2

    log_error("init done.")

    player_sprite = rl.LoadTexture("Assets/PNG/playerShip1_red.png")
    asteroid_sprite = rl.LoadTexture("Assets/PNG/Meteors/meteorBrown_med1.png")
    bullet_sprite = rl.LoadTexture("Assets/PNG/Lasers/laserBlue04.png")

    player = entity_create(.player)
    player.position = {0, 0}
    player.sprite = player_sprite

    init_world()

    game_state.current_cell = &game_state.cells[0]

	for !game_state.want_to_quit && !rl.WindowShouldClose() {
		rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)

		update()

        draw()
	}

	rl.CloseWindow()
}

init_world :: proc() {
    for y in 0..<WORLD_CELL_SIDE_SIZE {
        for x in 0..<WORLD_CELL_SIDE_SIZE {
            cell := Cell {
                cell_x = x,
                cell_y = y
            }

            for i in 0..<10 {
                e := entity_create(.asteroid)
                e.position = {rand.float32_range(f32(x * CELL_SIZE), f32(x * CELL_SIZE) + CELL_SIZE), rand.float32_range(f32(y * CELL_SIZE), f32(y * CELL_SIZE) + CELL_SIZE)}
                e.sprite = asteroid_sprite
                append(&cell.entities, e)
            }

            append(&game_state.cells, cell)
        }
    }
}

update :: proc() {
	//log_error("update")

    for &e in game_state.entities {
        if !e.allocated {
            continue 
        }

        //e.update(&e, rl.GetFrameTime())

        if e.kind == .asteroid {
            if collide(player, &e) == 2 {
                entity_destroy(&e)
            }
        }
    }

    if rl.IsKeyPressed(rl.KeyboardKey.Y) {
        camera.zoom += 0.5
    }
    if rl.IsKeyPressed(rl.KeyboardKey.U) {
        camera.zoom -= 0.5
    }

    player.update(player, rl.GetFrameTime())

    UpdateCamera(&cam, player.position, rl.GetFrameTime())

    camera.target = cam.position
}

UpdateCamera :: proc(cam : ^Camera_Custom, playerPos : rl.Vector2, delta_time : f32) {
    left   : f32 = cam.position.x - CAMERA_DEATH_ZONE_WIDTH / 2;
    right  : f32 = cam.position.x + CAMERA_DEATH_ZONE_WIDTH / 2;
    top    : f32 = cam.position.y - CAMERA_DEATH_ZONE_HEIGHT / 2;
    bottom : f32 = cam.position.y + CAMERA_DEATH_ZONE_HEIGHT / 2;

    smooth : f32 = 5.0

    // X
    if (playerPos.x < left) {
        cam.target.x = playerPos.x + CAMERA_DEATH_ZONE_WIDTH / 2;
    }
    else if (playerPos.x > right) {
        cam.target.x = playerPos.x - CAMERA_DEATH_ZONE_WIDTH / 2;
    }

    // Y
    if (playerPos.y < top) {
        cam.target.y = playerPos.y + CAMERA_DEATH_ZONE_HEIGHT / 2;
    }
    else if (playerPos.y > bottom) {
        cam.target.y = playerPos.y - CAMERA_DEATH_ZONE_HEIGHT / 2;
    }

    x := math.ceil(player.position.x / 2000) - 1
    y := math.ceil(player.position.y / 2000) - 1

    log_error("x", x, "y", y)

    if x < 0 {
        x = 0
    }
    if y < 0 {
        y = 0
    }

    game_state.current_cell = &game_state.cells[int(y * WORLD_CELL_SIDE_SIZE + x)]

    cam.position.x += (cam.target.x - cam.position.x) * smooth * delta_time;
    cam.position.y += (cam.target.y - cam.position.y) * smooth * delta_time;
}

draw :: proc() {
	//log_error("draw")

    rl.BeginDrawing()

    rl.BeginMode2D(camera)

    rl.DrawRectangle(0, 0, CELL_SIZE, CELL_SIZE, rl.ORANGE)

    for &e in game_state.current_cell.entities {
        if !e.allocated {
            continue 
        }

        e.draw(e)
    }

    if game_state.current_cell.cell_x > 0 {
        for &e in game_state.cells[game_state.current_cell.cell_y * WORLD_CELL_SIDE_SIZE +  game_state.current_cell.cell_x - 1].entities {
            if !e.allocated {
                continue 
            }

            e.draw(e)
        }
    }  
    if game_state.current_cell.cell_x < WORLD_CELL_SIDE_SIZE - 1 {
        for &e in game_state.cells[game_state.current_cell.cell_y * WORLD_CELL_SIDE_SIZE +  game_state.current_cell.cell_x + 1].entities {
            if !e.allocated {
                continue 
            }

            e.draw(e)
        }
    }
    if game_state.current_cell.cell_y > 0 {
        for &e in game_state.cells[(game_state.current_cell.cell_y - 1) * WORLD_CELL_SIDE_SIZE +  game_state.current_cell.cell_x].entities {
            if !e.allocated {
                continue 
            }

            e.draw(e)
        }
    }  
    if game_state.current_cell.cell_y < WORLD_CELL_SIDE_SIZE - 1 {
        for &e in game_state.cells[(game_state.current_cell.cell_y + 1) * WORLD_CELL_SIDE_SIZE +  game_state.current_cell.cell_x].entities {
            if !e.allocated {
                continue 
            }

            e.draw(e)
        }
    }

     player.draw(player)

    /*for &e in game_state.entities {
        if !e.allocated {
            continue 
        }

        //e.draw(&e)
    }*/

    rl.EndMode2D()

    rl.EndDrawing()
}