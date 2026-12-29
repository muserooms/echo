/* The sound of a call everywhere in this program: 1 channel (2 at the devices), 16 bit, 16 kHz.
   The Bluetooth chip unpacks mSBC to it, and brings a call in the older CVSD to the same rate. */
#pragma once

enum { MS = 16 };  /* samples in a millisecond */
