#!/bin/bash
# Prints the ID of an available iPhone simulator on the newest installed iOS.
set -euo pipefail
xcrun simctl list devices available --json | /usr/bin/python3 -c '
import json, sys
runtimes = json.load(sys.stdin)["devices"]
found = [
    (tuple(int(n) for n in name.rsplit("iOS-", 1)[1].split("-")), device["udid"])
    for name, devices in runtimes.items() if "iOS-" in name
    for device in devices if device["name"].startswith("iPhone")
]
if not found:
    sys.exit("No iPhone simulator is installed.")
print(max(found, key=lambda item: item[0])[1])
'
