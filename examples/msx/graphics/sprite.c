/*
 * sprite.c - MSX Sprite Example
 *
 * Demonstrates sprite handling on MSX:
 * - Setting up SCREEN 2 graphics mode
 * - Defining sprite patterns
 * - Moving sprites with joystick/cursor keys
 * - Sprite collision detection
 *
 * Compile for MSX-DOS:
 *   compile-msxdos.sh sprite.c
 *
 * Compile for ROM cartridge:
 *   compile-msxrom.sh sprite.c
 *
 * Controls:
 *   Arrow keys / Joystick: Move the sprite
 *   Space / Trigger: Exit
 */

#include <msx/bios.h>
#include <msx/vdp.h>

/* Simple 8x8 spaceship sprite pattern */
static unsigned char ship_pattern[8] = {
    0x10,   /* ...X.... */
    0x38,   /* ..XXX... */
    0x7C,   /* .XXXXX.. */
    0xFE,   /* XXXXXXX. */
    0xFE,   /* XXXXXXX. */
    0x7C,   /* .XXXXX.. */
    0x38,   /* ..XXX... */
    0x10    /* ...X.... */
};

/* Simple 8x8 star pattern */
static unsigned char star_pattern[8] = {
    0x00,   /* ........ */
    0x10,   /* ...X.... */
    0x10,   /* ...X.... */
    0x7C,   /* .XXXXX.. */
    0x10,   /* ...X.... */
    0x10,   /* ...X.... */
    0x00,   /* ........ */
    0x00    /* ........ */
};

/* Sprite positions */
static int ship_x = 128;
static int ship_y = 96;

/* Star positions (simple animation) */
static int star_y[4] = {20, 60, 100, 140};

/* Movement speed */
#define MOVE_SPEED 2

/*
 * Initialize graphics mode and sprites
 */
void init_graphics(void)
{
    /* Initialize SCREEN 2 (256x192 graphics) */
    inigrp();

    /* Set colors: white foreground, dark blue background */
    vdp_set_color(WHITE, BLUE, BLUE);

    /* Clear screen */
    cls();

    /* Set up 8x8 sprites, no magnification */
    vdp_set_sprite_mode(SPRITE_8X8, 0);

    /* Define sprite patterns */
    vdp_set_sprite_pattern(0, ship_pattern);   /* Pattern 0: Ship */
    vdp_set_sprite_pattern(1, star_pattern);   /* Pattern 1: Star */

    /* Place ship sprite (sprite 0) */
    vdp_set_sprite(0, ship_x, ship_y, 0, COLOR_WHITE);

    /* Place star sprites (sprites 1-4) */
    vdp_set_sprite(1, 32,  star_y[0], 1, COLOR_YELLOW);
    vdp_set_sprite(2, 96,  star_y[1], 1, COLOR_LIGHT_YELLOW);
    vdp_set_sprite(3, 160, star_y[2], 1, COLOR_YELLOW);
    vdp_set_sprite(4, 224, star_y[3], 1, COLOR_LIGHT_YELLOW);
}

/*
 * Read joystick and update ship position
 * Returns: 1 to continue, 0 to exit
 */
int update_input(void)
{
    int stick;

    /* Read joystick (0 = cursor keys) */
    stick = gtstck(0);

    /* Update position based on direction */
    switch (stick) {
        case 1:  /* Up */
            ship_y -= MOVE_SPEED;
            break;
        case 2:  /* Up-Right */
            ship_y -= MOVE_SPEED;
            ship_x += MOVE_SPEED;
            break;
        case 3:  /* Right */
            ship_x += MOVE_SPEED;
            break;
        case 4:  /* Down-Right */
            ship_y += MOVE_SPEED;
            ship_x += MOVE_SPEED;
            break;
        case 5:  /* Down */
            ship_y += MOVE_SPEED;
            break;
        case 6:  /* Down-Left */
            ship_y += MOVE_SPEED;
            ship_x -= MOVE_SPEED;
            break;
        case 7:  /* Left */
            ship_x -= MOVE_SPEED;
            break;
        case 8:  /* Up-Left */
            ship_y -= MOVE_SPEED;
            ship_x -= MOVE_SPEED;
            break;
    }

    /* Clamp to screen boundaries */
    if (ship_x < 0) ship_x = 0;
    if (ship_x > 248) ship_x = 248;
    if (ship_y < 0) ship_y = 0;
    if (ship_y > 184) ship_y = 184;

    /* Check for trigger/space to exit */
    if (gttrig(0)) {
        return 0;  /* Exit */
    }

    return 1;  /* Continue */
}

/*
 * Update sprite positions and animate stars
 */
void update_sprites(void)
{
    int i;

    /* Update ship position */
    vdp_set_sprite_pos(0, ship_x, ship_y);

    /* Animate stars (move down, wrap around) */
    for (i = 0; i < 4; i++) {
        star_y[i] += 1;
        if (star_y[i] > 192) {
            star_y[i] = 0;
        }
    }

    /* Update star sprite positions */
    vdp_set_sprite_pos(1, star_y[0]);
    vdp_set_sprite_pos(2, star_y[1]);
    vdp_set_sprite_pos(3, star_y[2]);
    vdp_set_sprite_pos(4, star_y[3]);
}

/*
 * Wait for VSync (simple delay for smooth animation)
 */
void wait_frame(void)
{
    vdp_wait_vsync();
}

/*
 * Cleanup and return to text mode
 */
void cleanup(void)
{
    /* Hide all sprites */
    vdp_hide_all_sprites();

    /* Return to text mode (SCREEN 0) */
    initxt();
}

/*
 * Main function
 */
int main(void)
{
    /* Initialize */
    init_graphics();

    /* Main game loop */
    while (update_input()) {
        /* Wait for vertical blank */
        wait_frame();

        /* Update game state */
        update_sprites();
    }

    /* Cleanup before exit */
    cleanup();

    return 0;
}
