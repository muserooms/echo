#include "chip.h"
#include <string.h>
#include <unistd.h>
#include "pcm.h"

#define TO_PHONE "/dev/snd/pcmC0D10p"
#define FROM_PHONE "/dev/snd/pcmC0D11c"

/* Measured on the device: with periods of 32 ms device 10 gets stuck, with 16 ms the microphone has gaps. */
enum { OUT_PERIOD = 24 * MS, IN_PERIOD = 16 * MS, PERIODS = 4 };
enum {
    LEAST = 24 * MS,    /* enough until the next block, 16 ms away */
    FILL = 40 * MS,     /* silence brings a dry device back up to this */
    MOST = 48 * MS,     /* the rest waits in the queue, where it can still be dropped */
    REST_MOST = OUT_PERIOD * PERIODS - 30 * MS,  /* more would make the write wait */
    REST_LEAST = 50 * MS,  /* nobody listens after a call, so play safe: running dry also stops the interrupt */
    LOOK_TURNS = 4,     /* look at the speaker every 64 ms */
    SETTLE_TURNS = 10,  /* the speaker has started: let it settle for 160 ms */
    SHUT_TURNS = 5,     /* closed for 100 ms: really closed */
};

void chip_init(chip_t *c) {
    memset(c, 0, sizeof *c);
    c->in = c->out = -1;
}

bool chip_busy(const chip_t *c) { return c->out >= 0; }

static int write_mono(chip_t *c, const int16_t *samples, unsigned count) {
    int16_t frames[2 * REST_MOST];
    for (unsigned i = 0; i < count; i++) frames[2 * i] = frames[2 * i + 1] = samples ? samples[i] : 0;
    return pcm_write(c->out, frames, count, &c->stats.said_slips);
}

/* Silence until upto samples wait, if fewer than least do. Returns 1 if it was needed, -1 on an error. */
static int fill(chip_t *c, unsigned least, unsigned upto) {
    unsigned waiting = pcm_waiting(c->out);
    if (waiting >= least) return 0;
    return write_mono(c, NULL, upto - waiting) ? -1 : 1;
}

static int restart(chip_t *c) {
    c->stats.restarts++;
    return pcm_reset(c->out) || fill(c, LEAST, FILL) < 0 ? -1 : 0;
}

int chip_start(chip_t *c) {
    memset(&c->stats, 0, sizeof c->stats);
    queue_init(&c->voice);
    c->turn = c->restart_at = 0;
    if (c->out < 0) {
        if ((c->out = pcm_open(TO_PHONE, 1, OUT_PERIOD, PERIODS)) < 0) return -1;
        if (fill(c, LEAST, FILL) < 0) return -1;
    }
    if (c->in < 0) c->in = pcm_open(FROM_PHONE, 0, IN_PERIOD, PERIODS);
    return c->in < 0 ? -1 : 0;
}

int chip_hear(chip_t *c, int16_t *block) {
    int16_t frames[2 * CHIP_BLOCK];
    if (pcm_read(c->in, frames, CHIP_BLOCK, &c->stats.heard_slips)) return -1;
    for (int i = 0; i < CHIP_BLOCK; i++) block[i] = frames[2 * i];
    c->stats.blocks++;
    return 0;
}

static int follow_speaker(chip_t *c) {
    if (++c->turn % LOOK_TURNS == 0) {
        speaker_look(&c->speaker);
        if (c->speaker.started) c->restart_at = c->turn + SETTLE_TURNS;
    }
    if (!c->restart_at || c->turn < c->restart_at) return 0;
    c->restart_at = 0;
    return restart(c);
}

int chip_say(chip_t *c, const int16_t *samples, unsigned count) {
    if (follow_speaker(c)) return -1;
    unsigned waiting = pcm_waiting(c->out);
    queue_settle(&c->voice, waiting);
    if (count) queue_add(&c->voice, samples, count);
    int16_t next[MOST];
    unsigned ready = waiting < MOST ? queue_take(&c->voice, next, MOST - waiting) : 0;
    if (ready && write_mono(c, next, ready)) return -1;
    int filled = fill(c, LEAST, FILL);
    if (filled > 0) c->stats.filled++;
    return filled < 0 ? -1 : 0;
}

void chip_stop(chip_t *c) {
    if (c->in >= 0) close(c->in);
    c->in = -1;
    c->quiet_turns = 0;
}

void chip_rest(chip_t *c) {
    speaker_look(&c->speaker);
    c->quiet_turns = c->speaker.open ? 0 : c->quiet_turns + 1;
    if (c->quiet_turns >= SHUT_TURNS) {
        close(c->out);
        c->out = -1;
        return;
    }
    fill(c, REST_LEAST, REST_MOST);  /* an error changes nothing: device 10 may only close with the speaker */
}
