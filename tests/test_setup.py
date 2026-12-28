"""Runs setup-kiosk.sh or setup-kiosk.ps1 against a pretend Echo Show (fake_adb.py).

    python3 tests/test_setup.py sh
    python3 tests/test_setup.py powershell      or pwsh, or a path to it
"""
import hashlib
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPTS = os.path.join(HERE, "..", "scripts")
OVERLAYS = ["MuseRoomsNoBars", "MuseRoomsVolumePanel", "MuseRoomsBtCoverArt"]
# Anything of this in the log means the device was changed.
CHANGES = re.compile(r"^(install|uninstall|push|reboot)|set-device-owner|disable-user|appops|mount|content insert|mkdir", re.M)

# what is wrong -> exit code, what it must say, whether it may change the device
CASES = {
    "none": (1, ["No device is connected"], False),
    "two": (1, ["2 devices are connected"], False),
    "unauthorized": (1, ["has not allowed this computer"], False),
    "other-model": (1, ["not an Echo Show 5 (it says 'oriole')"], False),
    "many": (1, ["does not run LineageOS", "API 28 is too old", "2 account(s)", "Only 1 MB is free on the device",
                 "Only 1 MB is free in the system area", "5 problem(s) above"], False),
    "no-root": (1, ["Rooted debugging is off"], False),
    "in-call": (1, ["conversation with Muse may be on"], False),
    "other-owner": (1, ["Another app manages the device (com.example.other)"], False),
    "own-build": (1, ["not a release build"], False),
    "bad-overlay": (1, ["MuseRoomsNoBars.apk is not the file of release v9.9.9"], False),
    "source": (1, ["This is the source copy"], False),
    "wrong-cert": (1, ["not signed with the MuseRooms release certificate"], True),
    "new": (0, ["No account on the device", "Signed with the MuseRooms release certificate", "Rooted debugging was left on", "Done. On a new"], True),
    "again": (0, ["Already the device owner", "Done. On a new"], True),
}


def write(path, text, mode="w"):
    with open(path, mode, **({} if "b" in mode else {"encoding": "utf-8", "newline": "\n"})) as f:
        f.write(text)


def run(shell, case):
    want_code, says, may_change = CASES[case]
    ps = "sh" != shell
    name = "setup-kiosk.ps1" if ps else "setup-kiosk.sh"
    with tempfile.TemporaryDirectory() as tmp:
        text = open(os.path.join(SCRIPTS, name), encoding="utf-8").read()
        sums = []
        for o in OVERLAYS:
            data = o.encode()
            sums.append(o + "=" + hashlib.sha256(data).hexdigest())
            write(os.path.join(tmp, o + ".apk"), data + (b"x" if case == "bad-overlay" and o == OVERLAYS[0] else b""), "wb")
        cert = hashlib.sha256(b"test certificate").hexdigest()
        text = re.sub(r"(APP_CERT=|\$AppCert = ')[0-9a-f]{64}", lambda m: m[1] + cert, text)
        if case != "source":
            q = "'" if ps else '"'
            for var, value in (("$Release = " if ps else "RELEASE=", "v9.9.9"), ("$OverlaySums = " if ps else "OVERLAY_SUMS=", " ".join(sums))):
                assert text.count("\n" + var + q + q + "\n") == 1, var
                text = text.replace("\n" + var + q + q + "\n", "\n" + var + q + value + q + "\n")
        # No waiting for a pretend device.
        text = text.replace("Start-Sleep -Seconds", "$null =") if ps else re.sub(r"\bsleep \d+", ":", text)
        script = os.path.join(tmp, name)
        write(script, text)
        state = os.path.join(tmp, "state")
        os.mkdir(state)
        fake = os.path.join(HERE, "fake_adb.py")
        if os.name == "nt":
            adb = os.path.join(tmp, "adb.cmd")
            write(adb, '@"%s" "%s" %%*\r\n' % (sys.executable, fake))
        else:
            adb = os.path.join(tmp, "adb")
            write(adb, '#!/bin/sh\nexec "%s" "%s" "$@"\n' % (sys.executable, fake))
            os.chmod(adb, 0o755)
        env = dict(os.environ, ADB=adb, FAKE=case, FAKE_DIR=state)
        env.pop("ANDROID_SERIAL", None)
        cmd = [shell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", script] if ps else ["sh", script]
        done = subprocess.run(cmd, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=240)
        out = done.stdout.decode("utf-8", "replace")
        flat = re.sub(r"\s+", " ", out)
        log_file = os.path.join(state, "log")
        log = open(log_file, encoding="utf-8").read() if os.path.exists(log_file) else ""
        wrong = ["exit code %d, not %d" % (done.returncode, want_code)] if done.returncode != want_code else []
        wrong += ["does not say: " + s for s in says if s not in flat]
        if not may_change and CHANGES.search(log):
            wrong.append("changed the device: " + CHANGES.search(log)[0])
        if case == "wrong-cert" and ("set-device-owner" in log or "appops" in log or "uninstall" not in log):
            wrong.append("went on with a wrong certificate, or left it installed")
        if want_code == 0 and ("reboot" not in log or "navigation_bar_hint" not in log or log.count("push ") != 3):
            wrong.append("did not finish the setup")
        if case == "new" and "set-device-owner io.github.muserooms/.kiosk.KioskAdminReceiver" not in log:
            wrong.append("did not set the device owner")
        return case, wrong, out + "\n--- adb ---\n" + log


shell = sys.argv[1]
failed = 0
with ThreadPoolExecutor(4) as pool:
    for case, wrong, detail in pool.map(lambda c: run(shell, c), CASES):
        print(("FAIL " if wrong else "ok   ") + case + "".join("\n     " + w for w in wrong))
        if wrong:
            failed += 1
            print(detail)
print("%d of %d passed" % (len(CASES) - failed, len(CASES)))
sys.exit(1 if failed else 0)
