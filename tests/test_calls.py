"""Runs setup-calls.sh or setup-calls.ps1 against a pretend Echo Show. What happens on the device itself
is tested by test_calls_device.py; here calls-device.sh only answers.

    python3 tests/test_calls.py sh
    python3 tests/test_calls.py powershell      or pwsh, or a path to it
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
FILES = ["calls-device.sh", "callaudio", "callaudio.rc", "MuseRoomsHfpClient.apk", "MuseRoomsVoiceCapable.apk", "MuseRoomsPbapClient.apk"]

# what is wrong -> options, exit code, what it must say, the steps asked of the device in order, whether it restarts
CASES = {
    "none": ([], 1, ["No device is connected"], [], False),
    "two": ([], 1, ["2 devices are connected"], [], False),
    "other-model": ([], 1, ["not an Echo Show 5 (it says 'oriole')"], [], False),
    "cronos": ([], 1, ["This is the 2nd (cronos)"], [], False),
    "no-root": ([], 1, ["Rooted debugging is off"], [], False),
    "bad-file": ([], 1, ["callaudio is not the file of release v9.9.9"], [], False),
    "source": ([], 1, ["This is the source copy"], [], False),
    "check-fails": ([], 1, ["NG said by check", "Nothing was changed"], ["check"], False),
    "install-fails": ([], 1, ["NG said by install", "See above"], ["check", "install"], False),
    "status-fails": ([], 1, ["NG said by status", "ndo to put everything back"], ["check", "install"] + ["status"] * 10, True),
    "new": ([], 0, ["OK said by check", "OK said by install", "OK said by status", "Done. If the iPhone"], ["check", "install", "status"], True),
    "undo": (["undo"], 0, ["OK said by undo", "Done. Calls stay on the iPhone again."], ["check-undo", "undo"], True),
}


def write(path, data):
    with open(path, "wb") as f:
        f.write(data if isinstance(data, bytes) else data.encode())


def run(shell, case):
    options, want_code, says, steps, restarts = CASES[case]
    ps = shell != "sh"
    name = "setup-calls.ps1" if ps else "setup-calls.sh"
    with tempfile.TemporaryDirectory() as tmp:
        text = open(os.path.join(SCRIPTS, name), encoding="utf-8").read()
        sums = []
        for f in FILES:
            sums.append(f + "=" + hashlib.sha256(f.encode()).hexdigest())
            write(os.path.join(tmp, f), f + ("x" if case == "bad-file" and f == "callaudio" else ""))
        if case != "source":
            q = "'" if ps else '"'
            for var, value in (("$Release = " if ps else "RELEASE=", "v9.9.9"), ("$FileSums = " if ps else "FILE_SUMS=", " ".join(sums))):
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
        cmd += [("-Undo" if ps else "--undo") for o in options]
        done = subprocess.run(cmd, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=240)
        out = done.stdout.decode("utf-8", "replace")
        flat = re.sub(r"\s+", " ", out)
        log_file = os.path.join(state, "log")
        log = open(log_file, encoding="utf-8").read() if os.path.exists(log_file) else ""
        wrong = ["exit code %d, not %d" % (done.returncode, want_code)] if done.returncode != want_code else []
        wrong += ["does not say: " + s for s in says if s not in flat]
        asked = re.findall(r"calls-device\.sh ([a-z-]+);", log)
        if asked != steps:
            wrong.append("asked the device for %s, not %s" % (asked, steps))
        if ("reboot" in log) != restarts:
            wrong.append("restarted" if "reboot" in log else "did not restart")
        if steps and log.count("push ") != len(FILES):
            wrong.append("did not copy every file")
        if steps and not re.search(r"rm -rf /data/local/tmp/muserooms-calls$", log, re.M):
            wrong.append("left its files on the device")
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
