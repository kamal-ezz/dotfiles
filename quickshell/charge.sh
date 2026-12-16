#!/usr/bin/env bash
set -eu
for battery in $(busctl --system call org.freedesktop.UPower /org/freedesktop/UPower org.freedesktop.UPower EnumerateDevices | tr -d '"'); do
  [[ $battery == */battery_* ]] || continue
  device=(org.freedesktop.UPower "$battery" org.freedesktop.UPower.Device)
  read_prop() { busctl --system get-property "${device[@]}" "$1" | cut -d' ' -f2 | tr -d '"'; }
  [[ $(read_prop PowerSupply) == true && $(read_prop ChargeThresholdSupported) == true ]] || continue
  if [[ $# == 1 ]]; then
    busctl --system call "${device[@]}" EnableChargeThreshold b "$1"
  fi
  file="/sys/class/power_supply/$(read_prop NativePath)/charge_types"
  if [[ -r $file ]]; then
    if grep -q '\[Long_Life\]' "$file"; then echo true; else echo false; fi
  else
    echo "$(read_prop ChargeThresholdEnabled) $(read_prop ChargeEndThreshold)"
  fi
  break
done
