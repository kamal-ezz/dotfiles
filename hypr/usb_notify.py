"""Show one notification per physical USB device."""

import html
import subprocess

import pyudev


def remember(devices, device):
    if device.sys_name.startswith("usb") or device.attributes.get("removable") == b"fixed":
        return
    product = device.attributes.get("product", b"").decode(errors="replace").strip()
    model = device.get("ID_MODEL", "USB device").replace("_", " ")
    devices[device.device_path] = product or device.get("ID_MODEL_FROM_DATABASE") or model


def main():
    context = pyudev.Context()
    monitor = pyudev.Monitor.from_netlink(context)
    monitor.filter_by("usb", "usb_device")
    monitor.start()

    # Cache names before removal makes the sysfs attributes disappear.
    devices = {}
    for device in context.list_devices(subsystem="usb", DEVTYPE="usb_device"):
        remember(devices, device)

    for device in iter(monitor.poll, None):
        if device.action == "add":
            remember(devices, device)
            name = devices.get(device.device_path)
            title = "USB device connected"
        elif device.action == "remove":
            name = devices.pop(device.device_path, None)
            title = "USB device disconnected"
        else:
            continue
        if name:
            subprocess.run(["notify-send", "-a", "USB", "-i", "drive-removable-media", "--", title, html.escape(name)])


if __name__ == "__main__":
    main()
