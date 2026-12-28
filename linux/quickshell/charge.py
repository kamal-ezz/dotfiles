import subprocess
import sys
from pathlib import Path

UPOWER = "org.freedesktop.UPower"
DEVICE = f"{UPOWER}.Device"


def busctl(*arguments):
    result = subprocess.run(["busctl", "--system", *arguments], stdout=subprocess.PIPE, text=True, check=True)
    return result.stdout.replace('"', "").split()


def read_property(battery, name):
    return busctl("get-property", UPOWER, battery, DEVICE, name)[1]


def find_battery():
    for path in busctl("call", UPOWER, "/org/freedesktop/UPower", UPOWER, "EnumerateDevices"):
        if "/battery_" not in path:
            continue
        if all(read_property(path, name) == "true" for name in ("PowerSupply", "ChargeThresholdSupported")):
            return path
    return None


def protection(battery):
    file = Path("/sys/class/power_supply") / read_property(battery, "NativePath") / "charge_types"
    if file.exists():
        return "true" if "[Long_Life]" in file.read_text() else "false"
    return f"{read_property(battery, 'ChargeThresholdEnabled')} {read_property(battery, 'ChargeEndThreshold')}"


def main():
    battery = find_battery()
    if not battery:
        return
    if len(sys.argv) == 2:
        busctl("call", UPOWER, battery, DEVICE, "EnableChargeThreshold", "b", sys.argv[1])
    print(protection(battery))


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        sys.exit(error.returncode)
