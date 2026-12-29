#define _GNU_SOURCE
#include "door.h"
#include <errno.h>
#include <stdlib.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>
#include "log.h"

#define SOCKET_FROM_INIT "ANDROID_SOCKET_callaudio"
#define APP_FOLDER "/data/data/io.github.muserooms"  /* belongs to the app's user */

int door_open(void) {
    const char *number = getenv(SOCKET_FROM_INIT);
    int door = number ? atoi(number) : -1;
    return door > 2 && !listen(door, 1) ? door : -1;
}

static int is_muserooms(uid_t uid) {
    struct stat app;
    return !stat(APP_FOLDER, &app) && app.st_uid == uid;
}

int door_admit(int door) {
    int visitor = accept4(door, NULL, NULL, SOCK_CLOEXEC | SOCK_NONBLOCK);
    if (visitor < 0) return -1;
    struct ucred who;
    socklen_t size = sizeof who;
    if (getsockopt(visitor, SOL_SOCKET, SO_PEERCRED, &who, &size) || !is_muserooms(who.uid)) {
        LOG("refused: not MuseRooms (user %d)", (int)who.uid);
        close(visitor);
        return -1;
    }
    int bytes = 4096;  /* about 0.2 s: sound that waits longer is too old to play */
    setsockopt(visitor, SOL_SOCKET, SO_SNDBUF, &bytes, sizeof bytes);
    return visitor;
}

int door_take(int visitor, int16_t *samples) {
    ssize_t n = recv(visitor, samples, DOOR_MAX * sizeof *samples, 0);
    if (n > 0) return (int)(n / (ssize_t)sizeof *samples);
    return n < 0 && (errno == EAGAIN || errno == EINTR) ? 0 : -1;
}

int door_give(int visitor, const int16_t *samples, unsigned count) {
    if (send(visitor, samples, count * sizeof *samples, MSG_NOSIGNAL) >= 0) return 1;
    return errno == EAGAIN || errno == EINTR ? 0 : -1;
}
