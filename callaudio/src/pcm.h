/* A raw ALSA sound device: 16 kHz, 2 channels, 16 bit. Functions return 0, or -1 with errno set. */
#pragma once
#include <stdint.h>

int pcm_open(const char *path, int play, unsigned period, unsigned periods);  /* the descriptor, or -1 */
/* Both wait until the frames are through. A gap (xrun) is counted in *slips and the device carries on. */
int pcm_read(int fd, int16_t *frames, unsigned count, unsigned *slips);
int pcm_write(int fd, const int16_t *frames, unsigned count, unsigned *slips);
/* Frames written and not yet played; 0 when the device has run dry. */
unsigned pcm_waiting(int fd);
/* Stops at once and throws away what waits. The next write starts the device again. */
int pcm_reset(int fd);
