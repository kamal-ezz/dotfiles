import json
import sys

from gi.repository import Gio, GLib

BLUEZ = "org.bluez"
DEVICE = "org.bluez.Device1"
AGENT_PATH = "/org/dotfiles/bluetooth_panel"

AGENT_XML = """
<node>
  <interface name="org.bluez.Agent1">
    <method name="Release"/>
    <method name="RequestPinCode"><arg type="o" direction="in"/><arg type="s" direction="out"/></method>
    <method name="DisplayPinCode"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
    <method name="RequestPasskey"><arg type="o" direction="in"/><arg type="u" direction="out"/></method>
    <method name="DisplayPasskey">
      <arg type="o" direction="in"/><arg type="u" direction="in"/><arg type="q" direction="in"/>
    </method>
    <method name="RequestConfirmation"><arg type="o" direction="in"/><arg type="u" direction="in"/></method>
    <method name="RequestAuthorization"><arg type="o" direction="in"/></method>
    <method name="AuthorizeService"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
    <method name="Cancel"/>
  </interface>
</node>
"""


def prop(proxy, name, default=None):
    value = proxy.get_cached_property(name) if proxy else None
    return value.unpack() if value is not None else default


class Agent:
    def __init__(self):
        self.invocation = None
        self.accepted = None
        self.bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
        self.manager = Gio.DBusObjectManagerClient.new_for_bus_sync(
            Gio.BusType.SYSTEM, Gio.DBusObjectManagerClientFlags.NONE, BLUEZ, "/", None, None, None
        )
        self.register_agent()

    def reply(self, stream, _condition):
        line = stream.readline()
        if not line:
            loop.quit()
            return False
        self.answer(line.strip() == "yes")
        return True

    def register_agent(self):
        info = Gio.DBusNodeInfo.new_for_xml(AGENT_XML).interfaces[0]
        try:
            self.agent_id = self.bus.register_object(AGENT_PATH, info, self.on_agent_call, None, None)
            for method, args in (
                ("RegisterAgent", (AGENT_PATH, "DisplayYesNo")),
                ("RequestDefaultAgent", (AGENT_PATH,)),
            ):
                self.bus.call_sync(
                    BLUEZ,
                    "/org/bluez",
                    "org.bluez.AgentManager1",
                    method,
                    GLib.Variant("(os)" if len(args) == 2 else "(o)", args),
                    None,
                    Gio.DBusCallFlags.NONE,
                    2000,
                    None,
                )
        except GLib.Error as error:
            sys.exit(f"Pairing agent unavailable: {error.message}")

    def name_of(self, path):
        obj = self.manager.get_object(path)
        device = obj.get_interface(DEVICE) if obj else None
        return prop(device, "Alias", "") or "The device"

    def ask(self, invocation, text, code="", question=True, accepted=None):
        if self.invocation:
            self.invocation.return_dbus_error("org.bluez.Error.Canceled", "Another request came in")
        self.invocation = invocation if question else None
        self.accepted = accepted
        print(json.dumps(dict(text=text, code=code, question=question)), flush=True)

    def answer(self, accept):
        if self.invocation:
            if accept:
                self.invocation.return_value(self.accepted)
            else:
                self.invocation.return_dbus_error("org.bluez.Error.Rejected", "Rejected in the panel")
        self.invocation = None
        print("{}", flush=True)

    def on_agent_call(self, _bus, _sender, _path, _interface, method, parameters, invocation):
        args = parameters.unpack()
        if method == "RequestConfirmation":
            device, passkey = args
            self.ask(invocation, f"Does {self.name_of(device)} show this code?", f"{passkey:06d}")
        elif method == "DisplayPasskey":
            device, passkey, _entered = args
            self.ask(
                invocation,
                f"Type this code on {self.name_of(device)}, then press Enter:",
                f"{passkey:06d}",
                question=False,
            )
            invocation.return_value(None)
        elif method == "DisplayPinCode":
            device, pin = args
            self.ask(invocation, f"Type this code on {self.name_of(device)}, then press Enter:", pin, question=False)
            invocation.return_value(None)
        elif method == "RequestAuthorization":
            (device,) = args
            self.ask(invocation, f"{self.name_of(device)} wants to pair with this computer.")
        elif method == "AuthorizeService":
            device, _uuid = args
            obj = self.manager.get_object(device)
            proxy = obj.get_interface(DEVICE) if obj else None
            if prop(proxy, "Paired", False):
                invocation.return_value(None)
            else:
                invocation.return_dbus_error("org.bluez.Error.Rejected", "Not paired")
        elif method == "RequestPinCode":
            (device,) = args
            self.ask(
                invocation,
                f"Pair with {self.name_of(device)} using this code?",
                "0000",
                accepted=GLib.Variant("(s)", ("0000",)),
            )
        elif method == "RequestPasskey":
            invocation.return_dbus_error("org.bluez.Error.Rejected", "Not supported")
        elif method == "Cancel":
            self.invocation = None
            print("{}", flush=True)
            invocation.return_value(None)
        else:
            invocation.return_value(None)


if __name__ == "__main__":
    loop = GLib.MainLoop()
    agent = Agent()
    GLib.io_add_watch(sys.stdin, GLib.PRIORITY_DEFAULT, GLib.IOCondition.IN | GLib.IOCondition.HUP, agent.reply)
    loop.run()
