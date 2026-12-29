/* What Android does with the Echo Show's speaker (sound device 23), seen from outside. */
#pragma once
#include <stdbool.h>

typedef struct {
    bool open;         /* Android holds the speaker, playing or not */
    bool started;      /* it began to play since the last look */
    char since[32];    /* when it began, as the kernel writes it */
} speaker_t;

void speaker_look(speaker_t *s);
