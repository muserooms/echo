#include "queue.h"
#include <string.h>

enum {
    TURNS = 125,    /* 2 s of 16 ms */
    RESERVE = 30 * MS,  /* always stay */
};

static void drop(queue_t *q, unsigned count) {
    q->count -= count;
    q->dropped += count;
    memmove(q->samples, q->samples + count, q->count * sizeof *q->samples);
}

void queue_init(queue_t *q) {
    memset(q, 0, sizeof *q);
    q->least = ~0u;
}

void queue_add(queue_t *q, const int16_t *samples, unsigned count) {
    if (count > QUEUE_MAX) {
        q->dropped += count - QUEUE_MAX;
        samples += count - QUEUE_MAX;
        count = QUEUE_MAX;
    }
    if (q->count + count > QUEUE_MAX) drop(q, q->count + count - QUEUE_MAX);
    memcpy(q->samples + q->count, samples, count * sizeof *samples);
    q->count += count;
}

unsigned queue_take(queue_t *q, int16_t *samples, unsigned most) {
    unsigned count = q->count < most ? q->count : most;
    memcpy(samples, q->samples, count * sizeof *samples);
    q->count -= count;
    memmove(q->samples, q->samples + count, q->count * sizeof *samples);
    return count;
}

void queue_settle(queue_t *q, unsigned ahead) {
    if (q->count + ahead < q->least) q->least = q->count + ahead;
    if (++q->turns < TURNS) return;
    unsigned spare = q->least > RESERVE ? q->least - RESERVE : 0;
    drop(q, spare < q->count ? spare : q->count);
    q->turns = 0;
    q->least = ~0u;
}
