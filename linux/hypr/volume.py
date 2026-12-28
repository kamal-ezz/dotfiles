#!/usr/bin/python3
import sys

from desktop import osd, read, run, usage

SPEAKER = "@DEFAULT_AUDIO_SINK@"
MICROPHONE = "@DEFAULT_AUDIO_SOURCE@"


def read_volume(device):
    line = read("wpctl", "get-volume", device)
    if not line:
        sys.exit(1)
    return int(float(line.split()[1]) * 100 + 0.5), "MUTED" in line


def show_speaker():
    percent, muted = read_volume(SPEAKER)
    if muted:
        osd(f"󰝟  Muted  {percent}%", value=percent)
        return
    icon = "󰕾" if percent >= 66 else "󰖀" if percent >= 33 else "󰕿"
    osd(f"{icon}  Volume  {percent}%", value=percent)


def show_microphone():
    _, muted = read_volume(MICROPHONE)
    osd("󰍭  Microphone off" if muted else "󰍬  Microphone on")


def main():
    match sys.argv[1:]:
        case ["up", *rest]:
            run("wpctl", "set-mute", SPEAKER, "0")
            run("wpctl", "set-volume", "-l", "1", SPEAKER, f"{rest[0] if rest else 5}%+")
            show_speaker()
        case ["down", *rest]:
            run("wpctl", "set-volume", SPEAKER, f"{rest[0] if rest else 5}%-")
            show_speaker()
        case ["mute", *_]:
            run("wpctl", "set-mute", SPEAKER, "toggle")
            show_speaker()
        case ["mic-mute", *_]:
            run("wpctl", "set-mute", MICROPHONE, "toggle")
            show_microphone()
        case _:
            usage("up|down [step]|mute|mic-mute")


if __name__ == "__main__":
    main()
