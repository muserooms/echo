#include "pcm.h"
#include "sound.h"
#include <errno.h>
#include <fcntl.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>
#include <sound/asound.h>

enum { RATE = 1000 * MS, CHANNELS = 2, BITS = 16 };

static void set_interval(struct snd_pcm_hw_params *p, int param, unsigned value) {
    struct snd_interval *i = &p->intervals[param - SNDRV_PCM_HW_PARAM_FIRST_INTERVAL];
    i->min = i->max = value;
    i->integer = 1;
}

static void set_mask(struct snd_pcm_hw_params *p, int param, int bit) {
    struct snd_mask *m = &p->masks[param - SNDRV_PCM_HW_PARAM_FIRST_MASK];
    memset(m, 0, sizeof *m);
    m->bits[bit >> 5] = 1u << (bit & 31);
}

static int configure(int fd, int play, unsigned period, unsigned periods) {
    struct snd_pcm_hw_params h;
    memset(&h, 0, sizeof h);
    for (int n = 0; n <= SNDRV_PCM_HW_PARAM_LAST_MASK - SNDRV_PCM_HW_PARAM_FIRST_MASK; n++)
        memset(&h.masks[n], 0xff, sizeof h.masks[n]);
    for (int n = 0; n <= SNDRV_PCM_HW_PARAM_LAST_INTERVAL - SNDRV_PCM_HW_PARAM_FIRST_INTERVAL; n++)
        h.intervals[n].max = ~0u;
    h.rmask = h.info = ~0u;
    set_mask(&h, SNDRV_PCM_HW_PARAM_ACCESS, SNDRV_PCM_ACCESS_RW_INTERLEAVED);
    set_mask(&h, SNDRV_PCM_HW_PARAM_FORMAT, SNDRV_PCM_FORMAT_S16_LE);
    set_interval(&h, SNDRV_PCM_HW_PARAM_SAMPLE_BITS, BITS);
    set_interval(&h, SNDRV_PCM_HW_PARAM_FRAME_BITS, BITS * CHANNELS);
    set_interval(&h, SNDRV_PCM_HW_PARAM_CHANNELS, CHANNELS);
    set_interval(&h, SNDRV_PCM_HW_PARAM_RATE, RATE);
    set_interval(&h, SNDRV_PCM_HW_PARAM_PERIOD_SIZE, period);
    set_interval(&h, SNDRV_PCM_HW_PARAM_PERIODS, periods);
    if (ioctl(fd, SNDRV_PCM_IOCTL_HW_PARAMS, &h)) return -1;

    struct snd_pcm_sw_params s;
    memset(&s, 0, sizeof s);
    s.period_step = 1;
    s.avail_min = period;
    s.start_threshold = play ? period : 1;
    s.stop_threshold = s.boundary = period * periods;
    while (s.boundary * 2 <= 0x7fffffffu - period * periods) s.boundary *= 2;
    if (ioctl(fd, SNDRV_PCM_IOCTL_SW_PARAMS, &s)) return -1;
    return ioctl(fd, SNDRV_PCM_IOCTL_PREPARE);
}

int pcm_open(const char *path, int play, unsigned period, unsigned periods) {
    int fd = open(path, O_RDWR | O_CLOEXEC);
    if (fd < 0) return -1;
    if (configure(fd, play, period, periods)) {
        int why = errno;
        close(fd);
        errno = why;
        return -1;
    }
    return fd;
}

static int transfer(int fd, unsigned long request, int16_t *frames, unsigned count, unsigned *slips) {
    for (int tries = 0; tries < 3; tries++) {
        struct snd_xferi x = {0, frames, count};
        if (!ioctl(fd, request, &x)) return 0;
        if (errno != EPIPE) return -1;
        ++*slips;
        if (ioctl(fd, SNDRV_PCM_IOCTL_PREPARE)) return -1;
    }
    errno = EPIPE;
    return -1;
}

int pcm_read(int fd, int16_t *frames, unsigned count, unsigned *slips) {
    return transfer(fd, SNDRV_PCM_IOCTL_READI_FRAMES, frames, count, slips);
}

int pcm_write(int fd, const int16_t *frames, unsigned count, unsigned *slips) {
    return transfer(fd, SNDRV_PCM_IOCTL_WRITEI_FRAMES, (int16_t *)frames, count, slips);
}

unsigned pcm_waiting(int fd) {
    snd_pcm_sframes_t n = 0;
    return ioctl(fd, SNDRV_PCM_IOCTL_DELAY, &n) || n < 0 ? 0 : (unsigned)n;
}

int pcm_reset(int fd) {
    return ioctl(fd, SNDRV_PCM_IOCTL_DROP) || ioctl(fd, SNDRV_PCM_IOCTL_PREPARE) ? -1 : 0;
}
