"""A pretend adb with a pretend Echo Show, for test_setup.py and test_calls.py. FAKE names what is wrong with it."""
import os
import re
import sys

DIR = os.environ["FAKE_DIR"]
FAKE = os.environ["FAKE"]
PKG = "io.github.muserooms"
CERT = b"test certificate".hex()


def has(name):
    return os.path.exists(os.path.join(DIR, name))


def put(name):
    open(os.path.join(DIR, name), "w").close()


def shell(cmd):
    props = {
        "ro.product.device": {"other-model": "oriole", "cronos": "cronos"}.get(FAKE, "checkers"),
        "ro.lineage.version": "" if FAKE == "many" else "18.1-test",
        "ro.build.version.sdk": "28" if FAKE == "many" else "30",
        "sys.boot_completed": "1",
    }
    owned = has("owner") or FAKE == "again"
    # What calls-device.sh says for setup-calls: only whether the step works.
    step = re.search(r"calls-device\.sh ([a-z-]+);", cmd)
    if step:
        bad = FAKE == step[1] + "-fails"
        return "  %s said by %s\nexit=%d" % ("NG" if bad else "OK", step[1], bad)
    installed = has("installed") or FAKE in ("new", "undo", "status-fails") and has("root") or FAKE in ("again", "in-call", "own-build")
    if cmd.startswith("getprop "):
        return props[cmd.split()[1]]
    if cmd == "id -u":
        return "0" if has("root") else "2000"
    if cmd.startswith("service call adbroot_service"):
        return "Result: Parcel(00000000 0000000%d   '........')" % (FAKE != "no-root")
    if cmd == "pm path " + PKG:
        return "package:/data/app/base.apk" if installed else ""
    if cmd.startswith("dumpsys activity service"):
        return "  2026-01-01T00:00:00Z call user_transcript" if FAKE == "in-call" else "  2026-01-01T00:00:00Z wake listening"
    if cmd == "dumpsys device_policy":
        name = PKG if owned else "com.example.other" if FAKE == "other-owner" else ""
        return "State:\n  Device Owner: \n    package=%s\n    User ID: 0\n  Enabled" % name if name else "State:\n"
    if cmd == "dumpsys account":
        return "User 0:\n  Accounts: %d" % (2 if FAKE == "many" else 0)
    if cmd.startswith("df -k"):
        return "Filesystem 1K-blocks Used Available Use%% Mounted\n/dev/x 9 9 %d 9%% /" % (1024 if FAKE == "many" else 900000)
    if "packages.xml" in cmd:
        key = b"another certificate".hex() if FAKE in ("wrong-cert", "own-build") else CERT
        return ('<package name="com.a" codePath="/a">\n<cert index="3" key="aa" />\n</package>\n'
                '<package name="com.b" codePath="/b">\n<cert index="9" key="%s" />\n</package>\n'
                '<package name="%s" codePath="/c">\n<cert index="9" />\n</package>' % (key, PKG))
    if "sha256sum" in cmd:  # echo <hex> | xxd -r -p | sha256sum
        import hashlib
        return hashlib.sha256(bytes.fromhex(cmd.split()[1])).hexdigest() + "  -"
    if "set-device-owner" in cmd:
        put("owner")
        return "Success: Device owner set"
    if cmd == "pm path com.android.launcher3":
        return "package:/system/launcher3.apk"
    return ""


args = sys.argv[1:]
with open(os.path.join(DIR, "log"), "a", encoding="utf-8") as log:
    log.write(" ".join(args) + "\n")
if args == ["devices"]:
    rows = {"none": [], "two": ["device", "device"], "unauthorized": ["unauthorized"]}.get(FAKE, ["device"])
    print("List of devices attached")
    for i, state in enumerate(rows):
        print("SERIAL%d\t%s" % (i, state))
elif args == ["get-state"]:
    if FAKE == "unauthorized":
        print("error: device unauthorized.", file=sys.stderr)
        sys.exit(1)
    print("device")
elif args == ["root"]:
    if FAKE != "no-root":
        put("root")
    print("restarting adbd as root", file=sys.stderr)
elif args[0] == "install":
    put("installed")
elif args[0] == "uninstall":
    os.remove(os.path.join(DIR, "installed"))
elif args[0] == "shell":
    # The real adb joins the words after its options with spaces.
    print(shell(" ".join(a for a in args[1:] if a != "-n")))
