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

    cam.position = {WINDOW_WIDTH / 2, WINDOW_HEIGHT / 2}

    CAMERA_DEATH_ZONE_WIDTH = WINDOW_WIDTH * 0.3
    CAMERA_DEATH_ZONE_HEIGHT = WINDOW_HEIGHT * 0.2

    log_error("init done.")

    player_sprite = rl.LoadTexture("Assets/PNG/playerShip1_red.png")
    asteroid_sprite = rl.LoadTexture("Assets/PNG/Meteors/meteorBrown_med1.png")
    bullet_sprite = rl.LoadTexture("Assets/PNG/Lasers/laserBlue04.png")

    player = entity_create(.player)
    player.position = {WINDOW_WIDTH / 2, WINDOW_HEIGHT / 2}
    player.sprite = player_sprite

    for i in 0..<10 {
        e := entity_create(.asteroid)
        e.position = {rand.float32_range(0, WINDOW_WIDTH), rand.float32_range(0, WINDOW_HEIGHT)}
        e.sprite = asteroid_sprite
    }

	for !game_state.want_to_quit && !rl.WindowShouldClose() {
		rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)

		update()

        draw()
	}

	rl.CloseWindow()
}

update :: proc() {
	//log_error("update")

    for &e in game_state.entities {
        if !e.allocated {
            continue 
        }

        e.update(&e, rl.GetFrameTime())

        if e.kind == .asteroid {
            if collide(player, &e) == 2 {
                entity_destroy(&e)
            }
        }
    }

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

    cam.position.x += (cam.target.x - cam.position.x) * smooth * delta_time;
    cam.position.y += (cam.target.y - cam.position.y) * smooth * delta_time;
}

draw :: proc() {
	//log_error("draw")

    rl.BeginDrawing()

    rl.BeginMode2D(camera)

    for &e in game_state.entities {
        if !e.allocated {
            continue 
        }

        e.draw(&e)
    }

    rl.EndMode2D()

    rl.EndDrawing()
}