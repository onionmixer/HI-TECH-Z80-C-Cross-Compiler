/*
 * beep.c - MSX PSG Sound Example
 *
 * Demonstrates PSG (AY-3-8910) sound on MSX:
 * - Basic tone generation
 * - Playing musical notes
 * - Simple melody playback
 * - Envelope effects
 *
 * Compile for MSX-DOS:
 *   compile-msxdos.sh beep.c
 *
 * Compile for ROM cartridge:
 *   compile-msxrom.sh beep.c
 *
 * The MSX PSG has:
 * - 3 tone channels (A, B, C)
 * - 1 noise generator
 * - Envelope generator
 * - Volume control per channel
 */

#include <stdio.h>
#include <msx/bios.h>
#include <msx/psg.h>

/* Note period table for octave 4 (middle octave) */
/* Period = 111860 / frequency */
static unsigned int note_periods[12] = {
    427,    /* C4  (262 Hz) */
    403,    /* C#4 (277 Hz) */
    380,    /* D4  (294 Hz) */
    359,    /* D#4 (311 Hz) */
    339,    /* E4  (330 Hz) */
    320,    /* F4  (349 Hz) */
    302,    /* F#4 (370 Hz) */
    285,    /* G4  (392 Hz) */
    269,    /* G#4 (415 Hz) */
    254,    /* A4  (440 Hz) */
    240,    /* A#4 (466 Hz) */
    226     /* B4  (494 Hz) */
};

/* Note names for display */
static char *note_names[12] = {
    "C", "C#", "D", "D#", "E", "F",
    "F#", "G", "G#", "A", "A#", "B"
};

/* Simple delay loop */
void delay(unsigned int count)
{
    volatile unsigned int i;
    for (i = 0; i < count; i++) {
        /* Empty loop for delay */
    }
}

/*
 * Play a single note
 * channel: 0=A, 1=B, 2=C
 * note: 0-11 (C to B)
 * octave: 0-7 (octave 4 is middle)
 * duration: delay count
 */
void play_note(int channel, int note, int octave, unsigned int duration)
{
    unsigned int period;

    /* Calculate period (shift for octave) */
    period = note_periods[note % 12];
    if (octave < 4) {
        period <<= (4 - octave);  /* Lower octave = longer period */
    } else if (octave > 4) {
        period >>= (octave - 4);  /* Higher octave = shorter period */
    }

    /* Set tone period */
    psg_tone(channel, period);

    /* Enable tone on channel, disable noise */
    psg_channel_on(channel, 1, 0);

    /* Set volume */
    psg_volume(channel, 12);

    /* Wait for duration */
    delay(duration);

    /* Silence channel */
    psg_volume(channel, 0);
}

/*
 * Play a simple beep
 */
void simple_beep(void)
{
    printf("Playing simple beep...\n");

    /* Use BIOS beep function */
    beep();

    delay(5000);
}

/*
 * Play ascending scale
 */
void play_scale(void)
{
    int note;

    printf("Playing C major scale...\n");

    /* C major scale: C D E F G A B C */
    int scale[] = {0, 2, 4, 5, 7, 9, 11, 12};  /* 12 = C5 */

    for (note = 0; note < 8; note++) {
        int n = scale[note];
        int oct = 4;

        if (n >= 12) {
            n -= 12;
            oct = 5;
        }

        printf("  %s%d\n", note_names[n], oct);
        play_note(PSG_CHANNEL_A, n, oct, 8000);
        delay(2000);
    }
}

/*
 * Play simple melody (Twinkle Twinkle Little Star)
 */
void play_melody(void)
{
    /* Melody: note (0-11), octave, duration */
    static unsigned char melody[] = {
        0, 4, 4,    /* C4 */
        0, 4, 4,    /* C4 */
        7, 4, 4,    /* G4 */
        7, 4, 4,    /* G4 */
        9, 4, 4,    /* A4 */
        9, 4, 4,    /* A4 */
        7, 4, 8,    /* G4 (long) */

        5, 4, 4,    /* F4 */
        5, 4, 4,    /* F4 */
        4, 4, 4,    /* E4 */
        4, 4, 4,    /* E4 */
        2, 4, 4,    /* D4 */
        2, 4, 4,    /* D4 */
        0, 4, 8,    /* C4 (long) */

        0xFF        /* End marker */
    };

    int i;

    printf("Playing melody...\n");

    i = 0;
    while (melody[i] != 0xFF) {
        int note = melody[i];
        int oct = melody[i + 1];
        int dur = melody[i + 2];

        play_note(PSG_CHANNEL_A, note, oct, dur * 3000);
        delay(1000);

        i += 3;
    }
}

/*
 * Demonstrate envelope effect
 */
void envelope_demo(void)
{
    printf("Envelope demo...\n");

    /* Set up tone on channel A */
    psg_tone(PSG_CHANNEL_A, note_periods[9]);  /* A4 = 440Hz */
    psg_channel_on(PSG_CHANNEL_A, 1, 0);

    /* Use envelope for volume */
    psg_envelope_vol(PSG_CHANNEL_A);

    /* Attack-Decay envelope */
    printf("  Attack-Decay\n");
    psg_envelope(2000, PSG_ENV_ATTACK);
    delay(20000);

    /* Sawtooth up */
    printf("  Sawtooth Up\n");
    psg_envelope(1000, PSG_ENV_SAW_UP);
    delay(30000);

    /* Triangle */
    printf("  Triangle\n");
    psg_envelope(1500, PSG_ENV_TRIANGLE_UP);
    delay(30000);

    /* Silence */
    psg_volume(PSG_CHANNEL_A, 0);
}

/*
 * Three-channel chord demo
 */
void chord_demo(void)
{
    printf("Three-channel chord (C major)...\n");

    /* C major chord: C4-E4-G4 */
    psg_tone(PSG_CHANNEL_A, note_periods[0]);   /* C4 */
    psg_tone(PSG_CHANNEL_B, note_periods[4]);   /* E4 */
    psg_tone(PSG_CHANNEL_C, note_periods[7]);   /* G4 */

    /* Enable all tone channels */
    psg_channel_on(PSG_CHANNEL_A, 1, 0);
    psg_channel_on(PSG_CHANNEL_B, 1, 0);
    psg_channel_on(PSG_CHANNEL_C, 1, 0);

    /* Set volumes */
    psg_volume(PSG_CHANNEL_A, 10);
    psg_volume(PSG_CHANNEL_B, 10);
    psg_volume(PSG_CHANNEL_C, 10);

    delay(40000);

    /* Silence all */
    psg_silence();
}

/*
 * Main function
 */
int main(void)
{
    printf("MSX PSG Sound Demo\n");
    printf("==================\n\n");

    /* Initialize PSG */
    psg_init();

    /* Run demos */
    simple_beep();
    delay(5000);

    play_scale();
    delay(5000);

    play_melody();
    delay(5000);

    envelope_demo();
    delay(5000);

    chord_demo();

    printf("\nDone!\n");
    printf("Press any key to exit...\n");

    /* Wait for keypress */
    chget();

    /* Make sure PSG is silent */
    psg_silence();

    return 0;
}
