#!/bin/bash
# greenboot red.d: this boot failed its health checks.
# 1. Leave a marker naming the image that failed, so astra-update-agent can explain the rollback
#    to the user after the system recovers.
# The boot screen message is shown on the *next* boot by astra-boot-message.service: on this boot the
# boot screen has already closed when the health checks run (verified, V4).
set -uo pipefail

mkdir -p /var/lib/astra
# rpm-ostree status (not bootc status): it also reports systems with layered packages.
rpm-ostree status --json 2>/dev/null | python3 -c '
import json, sys, time
d = next((d for d in json.load(sys.stdin).get("deployments", []) if d.get("booted")), {})
json.dump({"digest": d.get("container-image-reference-digest", ""), "version": d.get("version", ""),
           "time": int(time.time())}, open("/var/lib/astra/update-failed.json", "w"))
' || true

exit 0
