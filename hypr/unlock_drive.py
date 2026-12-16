"""Ask for an encrypted drive's passphrase when Dolphin mounts one.

KDE apps leave the question to a Plasma module (soliduiserver, in KDE's
background service, kded). Without Plasma nothing answers, and the mount never
ends. This takes that module's place on the session bus, and asks with fuzzel.
"""

import sys

from gi.repository import Gio, GLib

NAME = "org.kde.kded6"
PATH = "/modules/soliduiserver"
XML = """
<node>
  <interface name="org.kde.SolidUiServer">
    <method name="showPassphraseDialog">
      <arg name="udi" type="s" direction="in"/>
      <arg name="returnService" type="s" direction="in"/>
      <arg name="returnObject" type="s" direction="in"/>
      <arg name="wId" type="u" direction="in"/>
      <arg name="appId" type="s" direction="in"/>
    </method>
  </interface>
</node>
"""


def describe(udi):
    """The drive's label, or its device name, with its size."""
    name, size = udi.rsplit("/", 1)[-1], 0
    try:
        block = Gio.DBusProxy.new_for_bus_sync(
            Gio.BusType.SYSTEM,
            Gio.DBusProxyFlags.NONE,
            None,
            "org.freedesktop.UDisks2",
            udi,
            "org.freedesktop.UDisks2.Block",
            None,
        )
        label, bytes_ = (block.get_cached_property(key) for key in ("IdLabel", "Size"))
        name = (label and label.unpack()) or name
        size = bytes_.unpack() if bytes_ else 0
    except GLib.Error as error:
        print(f"No details for {udi}: {error.message}", file=sys.stderr)
    return f"{name} ({GLib.format_size_full(size, GLib.FormatSizeFlags.IEC_UNITS)})" if size else name


def answer(bus, service, path, passphrase):
    # The method's interface is named after the app, so leave it out. An empty
    # passphrase cancels the mount.
    message = Gio.DBusMessage.new_method_call(service, path, None, "passphraseReply")
    message.set_flags(Gio.DBusMessageFlags.NO_REPLY_EXPECTED)
    message.set_body(GLib.Variant("(s)", (passphrase,)))
    bus.send_message(message, Gio.DBusSendMessageFlags.NONE)


def ask(bus, udi, service, path):
    def done(prompt, result):
        passphrase = ""
        try:
            _, output, _ = prompt.communicate_utf8_finish(result)
            if prompt.get_successful():
                passphrase = output.removesuffix("\n")
        except GLib.Error as error:
            print(f"The prompt failed: {error.message}", file=sys.stderr)
        answer(bus, service, path, passphrase)

    try:
        prompt = Gio.Subprocess.new(
            [
                "fuzzel",
                "--dmenu",
                "--password",
                "--keyboard-focus=exclusive",
                f"--mesg=Unlock {describe(udi)}",
                "--prompt-only=Passphrase: ",
            ],
            Gio.SubprocessFlags.STDOUT_PIPE,
        )
        prompt.communicate_utf8_async(None, None, done)
    except GLib.Error as error:
        print(f"Could not ask: {error.message}", file=sys.stderr)
        answer(bus, service, path, "")


def on_call(bus, _sender, _path, _interface, _method, parameters, invocation):
    udi, service, path, _window, _app = parameters.unpack()
    # The app is frozen until this returns, so it comes before the question.
    invocation.return_value(None)
    ask(bus, udi, service, path)


def main():
    loop = GLib.MainLoop()
    lost = []

    def on_bus(bus, _name):
        bus.register_object(PATH, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], on_call, None, None)

    def on_lost(_bus, name):
        lost.append(name)
        loop.quit()

    Gio.bus_own_name(Gio.BusType.SESSION, NAME, Gio.BusNameOwnerFlags.NONE, on_bus, None, on_lost)
    loop.run()
    if lost:
        sys.exit(f"{NAME} is taken: is KDE's own kded running?")


if __name__ == "__main__":
    main()
