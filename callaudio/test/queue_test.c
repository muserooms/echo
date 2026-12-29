/* Runs on the computer: build.sh does it. */
#include <assert.h>
#include <stdio.h>
#include "../src/queue.h"

static int16_t in[4000], out[4000];

/* Our voice arrives burst turns apart, all at once. Returns the turns without enough to play. */
static unsigned play(queue_t *q, unsigned *ahead, int burst, int turns) {
    unsigned gaps = 0;
    for (int t = 1; t <= turns; t++) {
        *ahead = *ahead > 16 * MS ? *ahead - 16 * MS : 0;
        queue_settle(q, *ahead);
        if (t % burst == 0) queue_add(q, in, 16 * MS * (unsigned)burst);
        if (*ahead < 48 * MS) *ahead += queue_take(q, out, 48 * MS - *ahead);
        if (*ahead < 24 * MS) { *ahead = 40 * MS; gaps++; }
    }
    return gaps;
}

int main(void) {
    queue_t q;
    for (int i = 0; i < 4000; i++) in[i] = (int16_t)i;
    queue_init(&q);
    queue_add(&q, in, 300); queue_add(&q, in + 300, 100);
    assert(queue_take(&q, out, 350) == 350 && out[0] == 0 && out[349] == 349);
    assert(queue_take(&q, out, 350) == 50 && out[0] == 350 && q.dropped == 0);

    queue_add(&q, in, 2200); queue_add(&q, in + 2200, 500);  /* the newest stay */
    assert(q.count == QUEUE_MAX && q.dropped == 300 && q.samples[0] == 300 && q.samples[QUEUE_MAX - 1] == 2699);
    queue_init(&q); queue_add(&q, in, 4000); assert(q.samples[QUEUE_MAX - 1] == 3999);

    for (int burst = 1; burst <= 6; burst++) {  /* up to 96 ms apart: settles, then no gap and nothing lost */
        unsigned ahead = 0; queue_init(&q);
        play(&q, &ahead, burst, 600); q.dropped = 0;  /* 600: whole bursts */
        unsigned gaps = play(&q, &ahead, burst, 6000);
        printf("every %d ms: %u gaps, %u samples dropped, %u waiting\n", burst * 16, gaps, q.dropped, q.count + ahead);
        assert(gaps == 0 && q.dropped == 0);
    }
    unsigned ahead = 0; queue_init(&q); play(&q, &ahead, 6, 600); play(&q, &ahead, 1, 400);
    printf("even again: %u waiting\n", q.count + ahead); assert(q.count + ahead <= 50 * MS);
    puts("queue: ok"); return 0;
}
