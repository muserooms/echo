/*
 * The call's sound at the Bluetooth chip: device 11 brings the caller, device 10 takes our voice.
 * 16 kHz, 1 channel, 16 bit here.
 *
 * Device 10 shares interrupt 1 with the speaker, which leads to two rules:
 * - Closing device 10 switches the interrupt off. If Android is using the speaker then, its audio service
 *   hangs, and the screen with it. So after a call device 10 plays silence until the speaker is closed.
 * - The one that starts last sets how often the interrupt comes. The speaker can leave it too slow for
 *   itself, device 10 suits both. So device 10 starts again each time the speaker has started.
 */
#pragma once
#include <stdbool.h>
#include <stdint.h>
#include "queue.h"
#include "sound.h"
#include "speaker.h"

enum { CHIP_BLOCK = 16 * MS };  /* what chip_hear brings */

typedef struct {
    unsigned blocks, heard_slips, said_slips, filled, restarts;
} chip_stats_t;

typedef struct {
    int in, out;       /* -1 when closed */
    speaker_t speaker;
    queue_t voice;     /* ours, not yet in device 10 */
    unsigned turn, restart_at, quiet_turns;
    chip_stats_t stats;
} chip_t;

void chip_init(chip_t *c);
bool chip_busy(const chip_t *c);            /* device 10 is open and may not simply be closed */
int chip_start(chip_t *c);                  /* for a call */
int chip_hear(chip_t *c, int16_t *block);   /* waits for the next CHIP_BLOCK samples: the call's clock */
/* Our voice, count samples or 0 for none. Call once after each chip_hear. Never waits. */
int chip_say(chip_t *c, const int16_t *samples, unsigned count);
void chip_stop(chip_t *c);                  /* the call is over: device 10 stays on */
void chip_rest(chip_t *c);                  /* call every CHIP_REST_MS until chip_busy is false */

enum { CHIP_REST_MS = 20 };
