#include "speaker.h"
#include <stdio.h>
#include <string.h>

#define STATUS "/proc/asound/card0/pcm23p/sub0/status"

void speaker_look(speaker_t *s) {
    char line[80], since[sizeof s->since] = "";
    bool running = false;
    s->open = s->started = false;
    FILE *f = fopen(STATUS, "re");
    if (!f) return;
    while (fgets(line, sizeof line, f)) {
        if (!strncmp(line, "state:", 6)) {
            s->open = true;
            running = strstr(line, "RUNNING") != NULL;
        }
        sscanf(line, "trigger_time: %31s", since);
    }
    fclose(f);
    if (!running) return;
    s->started = strcmp(since, s->since) != 0;
    strcpy(s->since, since);
}
