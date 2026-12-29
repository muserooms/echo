/*
 * callaudio: carries the sound of a phone call between the Bluetooth chip and MuseRooms.
 * It opens the sound devices only while MuseRooms is connected, and knows nothing about calls,
 * the microphone or the speaker's volume: those are MuseRooms' part.
 */
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <string.h>
#include <unistd.h>
#include "chip.h"
#include "door.h"
#include "log.h"

static volatile sig_atomic_t leaving;
static void leave(int s) { (void)s; leaving = 1; }

static int knocked(int door, int wait_ms) {
    struct pollfd p = {door, POLLIN, 0};
    return poll(&p, 1, wait_ms) > 0;
}

/* One block each way. Returns -1 when MuseRooms has left or a sound device failed. */
static int relay(chip_t *chip, int app) {
    int16_t far[CHIP_BLOCK], near[4 * DOOR_MAX];
    if (chip_hear(chip, far)) { LOG("device 11: %s", strerror(errno)); return -1; }
    if (door_give(app, far, CHIP_BLOCK) < 0) return -1;
    unsigned count = 0;
    while (count <= 3 * DOOR_MAX) {
        int n = door_take(app, near + count);
        if (n < 0) return -1;
        if (!n) break;
        count += (unsigned)n;
    }
    if (chip_say(chip, near, count)) { LOG("device 10: %s", strerror(errno)); return -1; }
    return 0;
}

static void end_call(chip_t *chip, int *app) {
    const chip_stats_t *s = &chip->stats;
    close(*app);
    *app = -1;
    chip_stop(chip);
    LOG("MuseRooms left after %u ms; to the phone: %u samples dropped, %u gaps filled, %u slips; "
        "from it: %u slips; %u restarts", s->blocks * CHIP_BLOCK / MS, chip->voice.dropped, s->filled,
        s->said_slips, s->heard_slips, s->restarts);
}

int main(void) {
    int door = door_open(), app = -1;
    chip_t chip;
    chip_init(&chip);
    if (door < 0) { LOG("no socket: init starts this program"); return 1; }
    signal(SIGTERM, leave);
    LOG("ready");
    while (!leaving || chip_busy(&chip)) {
        int idle = app < 0;
        if (idle && !chip_busy(&chip)) {
            if (!knocked(door, -1)) continue;
        } else if (idle) {
            chip_rest(&chip);
            if (!chip_busy(&chip)) LOG("the speaker is closed, device 10 too");
        }
        if (!leaving && knocked(door, idle ? CHIP_REST_MS : 0)) {
            int next = door_admit(door);
            if (next >= 0) {  /* the newest connection wins: the old one may be a MuseRooms that hung */
                if (app >= 0) end_call(&chip, &app);
                app = next;
                LOG("MuseRooms is here");
                if (chip_start(&chip)) { LOG("no sound devices: %s", strerror(errno)); end_call(&chip, &app); }
            }
        }
        if (app >= 0 && (leaving || relay(&chip, app))) end_call(&chip, &app);
    }
    return 0;
}
