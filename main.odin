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
    player.sprite = player_sprite

    init_world()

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

            count := 15 + int(rand.float32_range(0, 10))

            for i in 0..<count {
                e := entity_create(.asteroid)
                e.position = {rand.float32_range(f32(x * CELL_SIZE), f32(x * CELL_SIZE) + CELL_SIZE), rand.float32_range(f32(y * CELL_SIZE), f32(y * CELL_SIZE) + CELL_SIZE)}
                e.sprite = asteroid_sprite
                e.cell = &cell
                e.size = 20 + rand.float32_range(0, 40)
                if rand.float32_range(0, 1) < 0.5 {
                    e.velocity = {rand.float32_range(-30, 30), rand.float32_range(-30, 30)}
                }
                append(&cell.entities, e)
            }

            append(&game_state.cells, cell)
        }
    }

    for x in 0..<10 {
        rand : int = int(rand.float32_range(0, f32(len(game_state.cells))))
        bh := entity_create(.black_hole)
        bh.cell = &game_state.cells[rand]
        bh.position = {f32(bh.cell.cell_x * CELL_SIZE + CELL_SIZE / 2), f32(bh.cell.cell_y * CELL_SIZE + CELL_SIZE / 2)}
        bh.sprite = asteroid_sprite
        bh.attraction_size = 1500
        bh.size = 500
        append(&game_state.cells[rand].entities, bh)

        if x == 5 {
            game_state.black_hole = bh
        }
    }


    player.cell = &game_state.cells[(WORLD_CELL_SIDE_SIZE / 2) * WORLD_CELL_SIDE_SIZE + (WORLD_CELL_SIDE_SIZE / 2)]
    append(&game_state.cells[0].entities, player)
    game_state.current_cell = player.cell
    player.position = {f32(player.cell.cell_x * CELL_SIZE + CELL_SIZE / 2), f32(player.cell.cell_y * CELL_SIZE + CELL_SIZE / 2)}
    game_state.start_point = player.position

    count := 100 + int(rand.float32_range(0, 10))
    cell := &game_state.cells[(player.cell.cell_y - 1) * WORLD_CELL_SIDE_SIZE + player.cell.cell_x]
    pos := generate_ring({f32(cell.cell_x * CELL_SIZE + CELL_SIZE / 2), f32(cell.cell_y * CELL_SIZE + CELL_SIZE / 2)}, 650, 800, count)
    
    for e in cell.entities {
        entity_destroy(e)
    }

    for i in 0..<count {
        e := entity_create(.asteroid)
        e.position = pos[i]
        e.sprite = asteroid_sprite
        e.cell = cell
        e.color = rl.GREEN
        e.size = 20 + rand.float32_range(0, 40)
        append(&cell.entities, e)
    }

}

update :: proc() {
	//log_error("update")
    for &e in game_state.entities {
        if !e.allocated {
            continue 
        }

        if e.kind != .bullet {
            continue
        }

        e.update(&e, rl.GetFrameTime())
    }

    for &e in game_state.current_cell.entities {
        if !e.allocated {
            continue 
        }

        if e.kind == .player {
            continue
        }

        e.update(e, rl.GetFrameTime())
    }

    cells_to_render := get_cells_to_render()

    for &c in cells_to_render {
         for &e in c.entities {
            if !e.allocated {
                continue 
            }

            e.update(e, rl.GetFrameTime())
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

    x := math.ceil(player.position.x / 2000) - 1
    y := math.ceil(player.position.y / 2000) - 1

    if x < 0 {
        x = 0
    }
    if y < 0 {
        y = 0
    }

    cell := &game_state.cells[int(y * WORLD_CELL_SIDE_SIZE + x)]
    
    if cell != player.cell {

        index := 0
        for e in player.cell.entities {
            if e == player {
                unordered_remove(&player.cell.entities, index)
                break
            }
            index += 1
        }
        player.cell = cell
        append(&cell.entities, player)
        game_state.current_cell = player.cell
    }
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

    cam.position.x += (cam.target.x - cam.position.x) * smooth * delta_time;
    cam.position.y += (cam.target.y - cam.position.y) * smooth * delta_time;
}

draw :: proc() {
	//log_error("draw")

    rl.BeginDrawing()

    rl.BeginMode2D(camera)

    rl.DrawRectangle(0, 0, CELL_SIZE, CELL_SIZE, rl.ORANGE)

    for &e in game_state.entities {
        if !e.allocated {
            continue 
        }

        if e.kind != .bullet {
            continue
        }

        e.draw(&e)
    }

    for &e in game_state.current_cell.entities {
        if !e.allocated {
            continue 
        }

        e.draw(e)
    }

    cells_to_render := get_cells_to_render()

    for &c in cells_to_render {
         for &e in c.entities {
            if !e.allocated {
                continue 
            }

            e.draw(e)
        }
    }

    player.draw(player)

    rl.EndMode2D()

    rl.DrawText(fmt.ctprint("x", player.cell.cell_x, "y", player.cell.cell_y), 0, 0, 20, rl.GREEN)
    rl.DrawText(fmt.ctprint("Go to x", game_state.black_hole.cell.cell_x, "y", game_state.black_hole.cell.cell_y), 0, 30, 20, rl.GREEN)

    rl.DrawText(fmt.ctprint("SPEED :", player.speed), 0, WINDOW_HEIGHT - 30, 20, rl.GREEN)
    rl.DrawText(fmt.ctprint("pos :", player.position), 0, WINDOW_HEIGHT - 60, 20, rl.GREEN)

    rl.EndDrawing()
}