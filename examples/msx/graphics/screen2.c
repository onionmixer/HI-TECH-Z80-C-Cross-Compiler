/*
 * screen2.c - MSX SCREEN 2 Graphics Example
 *
 * Demonstrates SCREEN 2 (256x192 graphics mode):
 * - Direct VRAM manipulation
 * - Pattern and color table setup
 * - Drawing primitives (pixels, lines, boxes)
 * - Tile-based graphics
 *
 * SCREEN 2 Memory Layout:
 *   Pattern Table:  0x0000-0x17FF (6KB, 768 patterns x 8 bytes)
 *   Name Table:     0x1800-0x1AFF (768 bytes, 32x24 tiles)
 *   Color Table:    0x2000-0x37FF (6KB, 768 patterns x 8 bytes)
 *   Sprite Attr:    0x1B00-0x1B7F (128 bytes, 32 sprites x 4)
 *   Sprite Pattern: 0x3800-0x3FFF (2KB, 256 patterns x 8)
 *
 * Compile for MSX-DOS:
 *   compile-msxdos.sh screen2.c
 */

#include <stdio.h>
#include <msx/bios.h>
#include <msx/vdp.h>

/* VRAM addresses for SCREEN 2 */
#define PATTERN_TABLE   0x0000
#define NAME_TABLE      0x1800
#define COLOR_TABLE     0x2000

/* Screen dimensions */
#define SCREEN_WIDTH    256
#define SCREEN_HEIGHT   192
#define TILE_WIDTH      32
#define TILE_HEIGHT     24

/*
 * Initialize SCREEN 2 with clean slate
 */
void init_screen2(void)
{
    int i;

    /* Initialize SCREEN 2 */
    inigrp();

    /* Clear pattern table (all black) */
    filvrm(PATTERN_TABLE, 0x00, 0x1800);

    /* Set up name table (sequential pattern numbers) */
    /* This creates a 1:1 mapping of tiles to screen positions */
    for (i = 0; i < 768; i++) {
        wrtvrm(NAME_TABLE + i, i & 0xFF);
    }

    /* Clear color table (white on black) */
    filvrm(COLOR_TABLE, 0xF1, 0x1800);

    /* Set border color */
    vdp_set_color(WHITE, BLACK, BLACK);
}

/*
 * Set a pixel at (x, y) with given color
 * SCREEN 2 uses pattern/color tables for graphics
 */
void pset(int x, int y, int color)
{
    unsigned int pattern_addr, color_addr;
    unsigned char pattern_byte, color_byte;
    int bit_pos;

    /* Bounds check */
    if (x < 0 || x >= SCREEN_WIDTH || y < 0 || y >= SCREEN_HEIGHT) {
        return;
    }

    /* Calculate pattern table address
     * Each 8x1 pixel row is stored as one byte
     * Pattern address = base + (y / 8) * 256 + (x / 8) * 8 + (y % 8)
     */
    pattern_addr = PATTERN_TABLE + (y / 8) * 256 + (x / 8) * 8 + (y % 8);
    color_addr = COLOR_TABLE + (y / 8) * 256 + (x / 8) * 8 + (y % 8);

    /* Calculate bit position (MSB = leftmost pixel) */
    bit_pos = 7 - (x % 8);

    /* Read current byte, set pixel bit */
    pattern_byte = rdvrm(pattern_addr);
    pattern_byte |= (1 << bit_pos);
    wrtvrm(pattern_addr, pattern_byte);

    /* Set color (foreground in upper nibble, background in lower) */
    color_byte = (color << 4) | 0x01;  /* Color on black background */
    wrtvrm(color_addr, color_byte);
}

/*
 * Draw a horizontal line
 */
void hline(int x1, int x2, int y, int color)
{
    int x;
    int temp;

    if (x1 > x2) {
        temp = x1; x1 = x2; x2 = temp;
    }

    for (x = x1; x <= x2; x++) {
        pset(x, y, color);
    }
}

/*
 * Draw a vertical line
 */
void vline(int x, int y1, int y2, int color)
{
    int y;
    int temp;

    if (y1 > y2) {
        temp = y1; y1 = y2; y2 = temp;
    }

    for (y = y1; y <= y2; y++) {
        pset(x, y, color);
    }
}

/*
 * Draw a line using Bresenham's algorithm
 */
void line(int x1, int y1, int x2, int y2, int color)
{
    int dx, dy, sx, sy, err, e2;

    dx = x2 - x1;
    if (dx < 0) dx = -dx;

    dy = y2 - y1;
    if (dy < 0) dy = -dy;
    dy = -dy;

    sx = (x1 < x2) ? 1 : -1;
    sy = (y1 < y2) ? 1 : -1;

    err = dx + dy;

    while (1) {
        pset(x1, y1, color);

        if (x1 == x2 && y1 == y2) break;

        e2 = err * 2;

        if (e2 >= dy) {
            err += dy;
            x1 += sx;
        }

        if (e2 <= dx) {
            err += dx;
            y1 += sy;
        }
    }
}

/*
 * Draw a rectangle (outline)
 */
void rect(int x1, int y1, int x2, int y2, int color)
{
    hline(x1, x2, y1, color);  /* Top */
    hline(x1, x2, y2, color);  /* Bottom */
    vline(x1, y1, y2, color);  /* Left */
    vline(x2, y1, y2, color);  /* Right */
}

/*
 * Draw a filled rectangle
 */
void fill_rect(int x1, int y1, int x2, int y2, int color)
{
    int y;

    for (y = y1; y <= y2; y++) {
        hline(x1, x2, y, color);
    }
}

/*
 * Draw a circle using midpoint algorithm
 */
void circle(int cx, int cy, int r, int color)
{
    int x = 0;
    int y = r;
    int d = 3 - 2 * r;

    while (x <= y) {
        /* Draw 8 symmetric points */
        pset(cx + x, cy + y, color);
        pset(cx - x, cy + y, color);
        pset(cx + x, cy - y, color);
        pset(cx - x, cy - y, color);
        pset(cx + y, cy + x, color);
        pset(cx - y, cy + x, color);
        pset(cx + y, cy - x, color);
        pset(cx - y, cy - x, color);

        if (d < 0) {
            d = d + 4 * x + 6;
        } else {
            d = d + 4 * (x - y) + 10;
            y--;
        }
        x++;
    }
}

/*
 * Demo: Draw a simple house
 */
void draw_house(int x, int y)
{
    /* House body */
    fill_rect(x, y + 40, x + 80, y + 100, COLOR_LIGHT_BLUE);
    rect(x, y + 40, x + 80, y + 100, COLOR_BLUE);

    /* Roof */
    line(x - 10, y + 40, x + 40, y, COLOR_RED);
    line(x + 40, y, x + 90, y + 40, COLOR_RED);
    line(x - 10, y + 40, x + 90, y + 40, COLOR_RED);

    /* Door */
    fill_rect(x + 30, y + 65, x + 50, y + 100, COLOR_DARK_RED);
    rect(x + 30, y + 65, x + 50, y + 100, COLOR_BLACK);

    /* Window */
    fill_rect(x + 55, y + 50, x + 75, y + 65, COLOR_CYAN);
    rect(x + 55, y + 50, x + 75, y + 65, COLOR_BLACK);
    vline(x + 65, y + 50, y + 65, COLOR_BLACK);
    hline(x + 55, x + 75, y + 57, COLOR_BLACK);
}

/*
 * Demo: Draw a simple tree
 */
void draw_tree(int x, int y)
{
    /* Trunk */
    fill_rect(x + 15, y + 50, x + 25, y + 80, COLOR_DARK_RED);

    /* Foliage (3 triangular layers) */
    int i;
    for (i = 0; i < 25; i++) {
        hline(x + 20 - i, x + 20 + i, y + 50 - i, COLOR_DARK_GREEN);
    }
    for (i = 0; i < 20; i++) {
        hline(x + 20 - i, x + 20 + i, y + 35 - i, COLOR_GREEN);
    }
    for (i = 0; i < 15; i++) {
        hline(x + 20 - i, x + 20 + i, y + 20 - i, COLOR_LIGHT_GREEN);
    }
}

/*
 * Main function
 */
int main(void)
{
    printf("MSX SCREEN 2 Graphics Demo\n");
    printf("Press any key to start...\n");
    chget();

    /* Initialize graphics */
    init_screen2();

    /* Draw sky (blue gradient effect using lines) */
    {
        int y;
        for (y = 0; y < 100; y++) {
            int color = (y < 50) ? COLOR_BLUE : COLOR_LIGHT_BLUE;
            hline(0, 255, y, color);
        }
    }

    /* Draw grass */
    fill_rect(0, 150, 255, 191, COLOR_GREEN);

    /* Draw sun */
    circle(220, 30, 20, COLOR_YELLOW);
    fill_rect(210, 20, 230, 40, COLOR_YELLOW);

    /* Draw house */
    draw_house(80, 60);

    /* Draw trees */
    draw_tree(20, 110);
    draw_tree(180, 120);

    /* Draw path */
    fill_rect(115, 165, 145, 191, COLOR_GRAY);

    /* Draw fence */
    {
        int x;
        for (x = 0; x < 80; x += 15) {
            fill_rect(x, 140, x + 5, 165, COLOR_LIGHT_YELLOW);
        }
        hline(0, 75, 145, COLOR_LIGHT_YELLOW);
        hline(0, 75, 160, COLOR_LIGHT_YELLOW);
    }

    /* Wait for keypress */
    chget();

    /* Return to text mode */
    initxt();

    printf("Graphics demo complete!\n");

    return 0;
}
