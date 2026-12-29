/*
 * Our voice on its way to device 10. MuseRooms sends it unevenly, so some of it waits here. How much is
 * needed shows by itself: a gap adds silence, which then stays as a reserve, and what was not needed for
 * two seconds is let go, so that the delay does not stay.
 */
#pragma once
#include <stdint.h>
#include "sound.h"

enum { QUEUE_MAX = 150 * MS };  /* older sound is too late */

typedef struct {
    int16_t samples[QUEUE_MAX];
    unsigned count, turns, least, dropped;
} queue_t;

void queue_init(queue_t *q);
/* The oldest goes when there is no room. */
void queue_add(queue_t *q, const int16_t *samples, unsigned count);
unsigned queue_take(queue_t *q, int16_t *samples, unsigned most);
/* Once each turn before queue_add: ahead is what still waits in the device. */
void queue_settle(queue_t *q, unsigned ahead);
