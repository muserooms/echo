"""Runs calls-device.sh, the part of setup-calls on the Echo Show, on a pretend device in a folder.

    python3 tests/test_calls_device.py
"""
import hashlib
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = open(os.path.join(HERE, "..", "scripts", "calls-device.sh"), encoding="utf-8").read()
PKG = "io.github.muserooms"
CERT = b"test certificate"
DRIVER = "system/vendor/lib/modules/mt76x8_bt.ko"
LIBRARY = "system/lib/libbluetooth.so"
FILES = ["callaudio", "callaudio.rc", "MuseRoomsHfpClient.apk", "MuseRoomsVoiceCapable.apk", "MuseRoomsPbapClient.apk"]


def sha(data):
    return hashlib.sha256(data).hexdigest()


def number(name):
    return [int(n) for n in re.search(r"^%s='?([\d ]+)'?" % name, SOURCE, re.M)[1].split()]


# Pretend files with the original bytes at the real places.
driver_was = bytes(b"\x42" * 121856)
library_was = bytes(b"\x07" * 700000)
for name in ("DRIVER", "LIBRARY"):
    data = bytearray(driver_was if name == "DRIVER" else library_was)
    for at in number(name + "_AT"):
        data[at] = 0
    is_ = bytearray(data)
    for at in number(name + "_AT"):
        is_[at] = 1 if name == "DRIVER" else 16
    if name == "DRIVER":
        driver_was, driver_is = bytes(data), bytes(is_)
    else:
        library_was, library_is = bytes(data), bytes(is_)

# The commands of Android it uses. PRETEND names what is wrong; what pm did is kept in $STATE/pm.
TOOLS = {
    "getprop": 'case $1 in ro.product.device) [ "$PRETEND" = cronos ] && echo cronos || echo checkers ;; ro.build.type) echo userdebug ;; init.svc.callaudio) echo running ;; esac',
    "getenforce": "echo Permissive",
    "pm": 'case "$1 $2" in "path "*) echo package:/data/app/base.apk ;; *) echo "$*" >>"$STATE/pm"; [ "$PRETEND" != pm-fails ] || [ "$1" != disable ] ;; esac',
    "dumpsys": r'''case "$*" in
"package permission "*) case "$*" in *SECRET*) echo "    prot=signature|privileged" ;; *) echo "    prot=normal" ;; esac ;;
"package "*) echo "    versionCode=$([ "$PRETEND" = old-app ] && echo 10 || echo 11) minSdk=30"
  echo "    requested permissions:"; echo "      android.permission.INTERNET"; echo "      android.permission.BLUETOOTH_PRIVILEGED"
  [ "$PRETEND" != new-permission ] || echo "      android.permission.READ_SECRET"; echo "    install permissions:" ;;
"activity service "*) case "$PRETEND" in in-call) echo "  Z wake phone_call" ;; *) echo "  Z wake listening" ;; esac ;;
device_policy) [ "$PRETEND" = no-kiosk ] || printf '  Device Owner: \n    admin=x\n    name=\n    package=io.github.muserooms\n' ;;
bluetooth_manager) printf '  state: ON\nProfile: HeadsetClientService\n' ;;
esac''',
    "df": 'printf "Filesystem 1K Used Available Use Mounted\n/dev/x 9 9 900000 9 /\n"',
    "mount": ":", "chown": ":", "chcon": ":", "sync": ":", "sleep": ":",
}
if sys.platform == "darwin":
    TOOLS["sha256sum"] = 'exec shasum -a 256 "$@"'


def tree(root):
    found = {}
    for folder, _, names in os.walk(root):
        for n in names:
            path = os.path.join(folder, n)
            found[os.path.relpath(path, root)] = open(path, "rb").read()
    return found


def put(root, name, data):
    path = os.path.join(root, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


class Device:
    def __init__(self, tmp, pretend=""):
        self.tmp, self.sys = tmp, os.path.join(tmp, "device")
        put(self.sys, DRIVER, driver_was if pretend != "other-driver" else b"another driver")
        put(self.sys, LIBRARY, library_was)
        put(self.sys, "data/app/base.apk", b"the app")
        put(self.sys, "data/system/packages.xml",
            ('<package name="com.a" codePath="/a">\n<cert index="3" key="aa" />\n</package>\n'
             '<package name="com.b" codePath="/b">\n<cert index="9" key="%s" />\n</package>\n'
             '<package name="%s" codePath="/c">\n<cert index="9" />\n</package>\n' % (CERT.hex(), PKG)).encode())
        for d in ("system/product/overlay", "system/bin", "system/etc/init", "system/etc/permissions", "system/etc/sysconfig", "system/priv-app"):
            os.makedirs(os.path.join(self.sys, d))
        if pretend == "system-app":
            put(self.sys, "system/priv-app/MuseRooms/MuseRooms.apk", b"made a system app by the owner")
        text = SOURCE
        for old, new in (("DRIVER_WAS", driver_was), ("DRIVER_IS", driver_is), ("LIBRARY_WAS", library_was), ("LIBRARY_IS", library_is)):
            text = re.sub(r"^%s=\w+" % old, "%s=%s" % (old, sha(new)), text, flags=re.M)
        put(tmp, "here/calls-device.sh", text.encode())
        for f in FILES:
            put(tmp, "here/" + f, f.encode())
        for name, body in TOOLS.items():
            put(tmp, "tools/" + name, ("#!/bin/sh\n" + body + "\n").encode())
            os.chmod(os.path.join(tmp, "tools", name), 0o755)
        self.env = dict(os.environ, SYS=self.sys, PRETEND=pretend, STATE=tmp, TEST_CERT=sha(CERT),
                        PATH=os.path.join(tmp, "tools") + os.pathsep + os.environ["PATH"])

    def do(self, what):
        done = subprocess.run(["sh", os.path.join(self.tmp, "here/calls-device.sh"), what], env=self.env,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=60)
        return done.returncode, done.stdout.decode()

    def pm(self):
        path = os.path.join(self.tmp, "pm")
        return open(path).read() if os.path.exists(path) else ""


def refuses(pretend, says):
    """Every check that fails stops the installation too, with nothing changed."""
    with tempfile.TemporaryDirectory() as tmp:
        d = Device(tmp, pretend)
        before = tree(d.sys)
        code, out = d.do("check")
        assert code == 1 and says in out, out
        code, out = d.do("install")
        assert code == 1 and "Nothing was changed" in out, out
        assert tree(d.sys) == before and not d.pm()


def sets_up_and_undoes(pretend):
    with tempfile.TemporaryDirectory() as tmp:
        d = Device(tmp, pretend)
        before = tree(d.sys)
        code, out = d.do("check")
        assert code == 0 and "NG" not in out, out
        assert tree(d.sys) == before and not d.pm()
        for _ in range(2):  # again: the same
            code, out = d.do("install")
            assert code == 0, out
            after = tree(d.sys)
            assert after[DRIVER] == driver_is and after[LIBRARY] == library_is
            assert after["system/bin/callaudio"] == b"callaudio" and after["system/etc/init/callaudio.rc"] == b"callaudio.rc"
            assert len([p for p in after if p.startswith("system/product/overlay/")]) == 3
            assert ("system/etc/muserooms-calls" in after) == (pretend != "system-app")
            assert after["system/priv-app/MuseRooms/MuseRooms.apk"] == (before.get("system/priv-app/MuseRooms/MuseRooms.apk") or b"the app")
            assert not [p for p in after if p.endswith(".new")]
        assert "disable com.android.bluetooth/.hfpclient.connserv.HfpClientConnectionService" in d.pm()
        code, out = d.do("status")
        assert code == 0, out
        code, out = d.do("undo")
        assert code == 0, out
        assert tree(d.sys) == before
        assert d.pm().count("default-state ") == 4
        code, out = d.do("status")
        assert code == 1 and "library is not set" in out, out


def puts_back_after_a_failure():
    with tempfile.TemporaryDirectory() as tmp:
        d = Device(tmp, "pm-fails")
        before = tree(d.sys)
        code, out = d.do("install")
        assert code == 1 and "everything was put back" in out, out
        assert tree(d.sys) == before


def undo_waits_for_a_call():
    with tempfile.TemporaryDirectory() as tmp:
        d = Device(tmp, "in-call")
        code, out = d.do("undo")
        assert code == 1 and "may be on" in out and not d.pm(), out


TESTS = {
    "another driver": lambda: refuses("other-driver", "driver is not the one"),
    "2nd generation": lambda: refuses("cronos", "1st generation"),
    "old MuseRooms": lambda: refuses("old-app", "too old"),
    "a permission this does not know": lambda: refuses("new-permission", "READ_SECRET"),
    "no kiosk": lambda: refuses("no-kiosk", "run setup-kiosk first"),
    "in a call": lambda: refuses("in-call", "may be on"),
    "set up twice, then undo": lambda: sets_up_and_undoes(""),
    "a system app before stays one": lambda: sets_up_and_undoes("system-app"),
    "a step fails": puts_back_after_a_failure,
    "undo in a call": undo_waits_for_a_call,
}
failed = 0
for name, test in TESTS.items():
    try:
        test()
        print("ok   " + name)
    except AssertionError as e:
        failed += 1
        print("FAIL %s\n%s" % (name, e))
print("%d of %d passed" % (len(TESTS) - failed, len(TESTS)))
sys.exit(1 if failed else 0)
