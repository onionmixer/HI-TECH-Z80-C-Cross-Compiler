/*
 * melody.c - MSX Music Player Example
 *
 * Demonstrates advanced PSG sound programming:
 * - Multi-channel music playback
 * - Note duration and tempo control
 * - Simple music notation format
 * - Basic music sequencer
 *
 * Compile for MSX-DOS:
 *   compile-msxdos.sh melody.c
 *
 * Compile for ROM cartridge:
 *   compile-msxrom.sh melody.c
 */

#include <stdio.h>
#include <msx/bios.h>
#include <msx/psg.h>
#include <msx/system.h>

/* ============================================
 * Music Constants
 * ============================================ */

/* Note definitions (0-11 for C-B, 0xFF for rest) */
#define NOTE_C      0
#define NOTE_CS     1
#define NOTE_D      2
#define NOTE_DS     3
#define NOTE_E      4
#define NOTE_F      5
#define NOTE_FS     6
#define NOTE_G      7
#define NOTE_GS     8
#define NOTE_A      9
#define NOTE_AS     10
#define NOTE_B      11
#define NOTE_REST   0xFF

/* Duration values (in ticks, 1 tick = ~20ms at 50Hz) */
#define DUR_WHOLE   32
#define DUR_HALF    16
#define DUR_QUARTER 8
#define DUR_EIGHTH  4
#define DUR_16TH    2

/* End of song marker */
#define END_SONG    0xFE

/* Note period table for octave 4 */
static unsigned int periods_oct4[12] = {
    427,    /* C4  */
    403,    /* C#4 */
    380,    /* D4  */
    359,    /* D#4 */
    339,    /* E4  */
    320,    /* F4  */
    302,    /* F#4 */
    285,    /* G4  */
    269,    /* G#4 */
    254,    /* A4  */
    240,    /* A#4 */
    226     /* B4  */
};

/* Note names for display */
static char *note_names[12] = {
    "C ", "C#", "D ", "D#", "E ", "F ",
    "F#", "G ", "G#", "A ", "A#", "B "
};

/* ============================================
 * Music Data Format
 * ============================================
 * Each note is 3 bytes: note, octave, duration
 * Use END_SONG to mark end of track
 */

/* Melody: "Mary Had a Little Lamb" */
static unsigned char melody_mary[] = {
    NOTE_E, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_C, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_HALF,

    NOTE_D, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_HALF,

    NOTE_E, 4, DUR_QUARTER,
    NOTE_G, 4, DUR_QUARTER,
    NOTE_G, 4, DUR_HALF,

    NOTE_E, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_C, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,

    NOTE_D, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_C, 4, DUR_WHOLE,

    END_SONG
};

/* Melody: "Ode to Joy" (Beethoven) */
static unsigned char melody_joy[] = {
    NOTE_E, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_F, 4, DUR_QUARTER,
    NOTE_G, 4, DUR_QUARTER,

    NOTE_G, 4, DUR_QUARTER,
    NOTE_F, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,

    NOTE_C, 4, DUR_QUARTER,
    NOTE_C, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,

    NOTE_E, 4, DUR_QUARTER + DUR_EIGHTH,
    NOTE_D, 4, DUR_EIGHTH,
    NOTE_D, 4, DUR_HALF,

    NOTE_E, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_F, 4, DUR_QUARTER,
    NOTE_G, 4, DUR_QUARTER,

    NOTE_G, 4, DUR_QUARTER,
    NOTE_F, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,

    NOTE_C, 4, DUR_QUARTER,
    NOTE_C, 4, DUR_QUARTER,
    NOTE_D, 4, DUR_QUARTER,
    NOTE_E, 4, DUR_QUARTER,

    NOTE_D, 4, DUR_QUARTER + DUR_EIGHTH,
    NOTE_C, 4, DUR_EIGHTH,
    NOTE_C, 4, DUR_HALF,

    END_SONG
};

/* Simple bass line (for accompaniment) */
static unsigned char bass_line[] = {
    NOTE_C, 3, DUR_HALF,
    NOTE_G, 2, DUR_HALF,
    NOTE_C, 3, DUR_HALF,
    NOTE_G, 2, DUR_HALF,
    NOTE_C, 3, DUR_HALF,
    NOTE_F, 2, DUR_HALF,
    NOTE_G, 2, DUR_WHOLE,

    NOTE_C, 3, DUR_HALF,
    NOTE_G, 2, DUR_HALF,
    NOTE_C, 3, DUR_HALF,
    NOTE_G, 2, DUR_HALF,
    NOTE_C, 3, DUR_HALF,
    NOTE_G, 2, DUR_HALF,
    NOTE_C, 3, DUR_WHOLE,

    END_SONG
};

/* ============================================
 * Music Player State
 * ============================================ */

typedef struct {
    unsigned char *data;    /* Pointer to music data */
    unsigned int pos;       /* Current position in data */
    unsigned char duration; /* Remaining duration of current note */
    unsigned char volume;   /* Channel volume */
} Channel;

static Channel channels[3];
static unsigned int tempo_counter;
static unsigned int tempo_divider = 3;  /* Speed adjustment */

/* ============================================
 * Music Functions
 * ============================================ */

/*
 * Get period for note and octave
 */
unsigned int get_period(unsigned char note, unsigned char octave)
{
    unsigned int period;

    if (note >= 12 || note == NOTE_REST) {
        return 0;  /* Rest or invalid */
    }

    period = periods_oct4[note];

    /* Adjust for octave */
    if (octave < 4) {
        period <<= (4 - octave);
    } else if (octave > 4) {
        period >>= (octave - 4);
    }

    return period;
}

/*
 * Initialize music player
 */
void music_init(void)
{
    int i;

    psg_init();

    for (i = 0; i < 3; i++) {
        channels[i].data = 0;
        channels[i].pos = 0;
        channels[i].duration = 0;
        channels[i].volume = 12;
    }

    tempo_counter = 0;
}

/*
 * Set music data for a channel
 */
void music_set_channel(int ch, unsigned char *data)
{
    if (ch >= 0 && ch < 3) {
        channels[ch].data = data;
        channels[ch].pos = 0;
        channels[ch].duration = 0;
    }
}

/*
 * Process one tick of music
 * Returns: 1 if music is still playing, 0 if all channels done
 */
int music_tick(void)
{
    int ch;
    int playing = 0;

    for (ch = 0; ch < 3; ch++) {
        Channel *c = &channels[ch];

        if (c->data == 0) continue;

        /* Decrement duration counter */
        if (c->duration > 0) {
            c->duration--;
            playing = 1;
            continue;
        }

        /* Get next note */
        unsigned char note = c->data[c->pos];

        if (note == END_SONG) {
            /* End of track - silence channel */
            psg_volume(ch, 0);
            c->data = 0;
            continue;
        }

        unsigned char octave = c->data[c->pos + 1];
        unsigned char duration = c->data[c->pos + 2];

        c->pos += 3;
        c->duration = duration;

        if (note == NOTE_REST) {
            /* Rest - silence channel */
            psg_volume(ch, 0);
        } else {
            /* Play note */
            unsigned int period = get_period(note, octave);
            psg_tone(ch, period);
            psg_channel_on(ch, 1, 0);
            psg_volume(ch, c->volume);
        }

        playing = 1;
    }

    return playing;
}

/*
 * Wait for one frame (VSYNC)
 */
void wait_vsync(void)
{
    unsigned int start = GET_TIMER();
    while (GET_TIMER() == start) {
        /* Wait */
    }
}

/*
 * Play music until complete or key pressed
 */
void music_play(void)
{
    while (1) {
        /* Check for keypress to stop */
        if (chsns()) {
            chget();  /* Consume the key */
            break;
        }

        /* Wait for tempo */
        wait_vsync();
        tempo_counter++;

        if (tempo_counter >= tempo_divider) {
            tempo_counter = 0;

            if (!music_tick()) {
                break;  /* Music finished */
            }
        }
    }

    /* Silence all channels */
    psg_silence();
}

/*
 * Display now playing info
 */
void show_now_playing(char *title)
{
    printf("\n  Now playing: %s\n", title);
    printf("  Press any key to skip...\n\n");
}

/* ============================================
 * Demo Songs
 * ============================================ */

void play_mary(void)
{
    show_now_playing("Mary Had a Little Lamb");

    music_init();
    music_set_channel(0, melody_mary);
    tempo_divider = 4;
    music_play();
}

void play_joy(void)
{
    show_now_playing("Ode to Joy");

    music_init();
    music_set_channel(0, melody_joy);
    tempo_divider = 4;
    music_play();
}

void play_joy_with_bass(void)
{
    show_now_playing("Ode to Joy (with bass)");

    music_init();
    music_set_channel(0, melody_joy);
    music_set_channel(1, bass_line);
    channels[1].volume = 8;  /* Lower bass volume */
    tempo_divider = 4;
    music_play();
}

/*
 * Interactive piano mode
 */
void piano_mode(void)
{
    static unsigned char key_notes[] = {
        /* Row: Z X C V B N M */
        NOTE_C, NOTE_D, NOTE_E, NOTE_F, NOTE_G, NOTE_A, NOTE_B
    };

    printf("\n  Piano Mode\n");
    printf("  Keys: Z X C V B N M = C D E F G A B\n");
    printf("  Press ESC to exit\n\n");

    while (1) {
        char key = chget();

        /* ESC to exit */
        if (key == 0x1B) break;

        unsigned char note = NOTE_REST;

        switch (key) {
            case 'z': case 'Z': note = NOTE_C; break;
            case 'x': case 'X': note = NOTE_D; break;
            case 'c': case 'C': note = NOTE_E; break;
            case 'v': case 'V': note = NOTE_F; break;
            case 'b': case 'B': note = NOTE_G; break;
            case 'n': case 'N': note = NOTE_A; break;
            case 'm': case 'M': note = NOTE_B; break;
        }

        if (note != NOTE_REST) {
            unsigned int period = get_period(note, 4);

            printf("  %s4 ", note_names[note]);

            psg_tone(0, period);
            psg_channel_on(0, 1, 0);
            psg_volume(0, 12);

            /* Short delay */
            {
                volatile int i;
                for (i = 0; i < 10000; i++);
            }

            psg_volume(0, 0);
        }
    }

    printf("\n");
    psg_silence();
}

/* ============================================
 * Main Menu
 * ============================================ */

int main(void)
{
    char choice;

    printf("MSX Music Player Demo\n");
    printf("=====================\n\n");

    while (1) {
        printf("Select a song:\n");
        printf("  1. Mary Had a Little Lamb\n");
        printf("  2. Ode to Joy\n");
        printf("  3. Ode to Joy (with bass)\n");
        printf("  4. Piano Mode\n");
        printf("  Q. Quit\n\n");
        printf("Choice: ");

        choice = chget();
        chput(choice);
        printf("\n");

        switch (choice) {
            case '1':
                play_mary();
                break;
            case '2':
                play_joy();
                break;
            case '3':
                play_joy_with_bass();
                break;
            case '4':
                piano_mode();
                break;
            case 'q':
            case 'Q':
                printf("\nGoodbye!\n");
                psg_silence();
                return 0;
            default:
                printf("Invalid choice\n\n");
                break;
        }

        printf("\n");
    }

    return 0;
}
