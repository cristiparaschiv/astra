#!/usr/bin/env python3
"""Print what a screen reader sees in the Astra shell (AT-SPI tree of the qs process).
Run in the dev VM session: python3 tools/dev/a11y-dump.py [max-depth]"""
import sys
import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi

max_depth = int(sys.argv[1]) if len(sys.argv) > 1 else 30
desktop = Atspi.get_desktop(0)
apps = [desktop.get_child_at_index(i) for i in range(desktop.get_child_count())]
shell = [a for a in apps if a and (a.get_name() or "").lower() in ("quickshell", "qs")]
if not shell:
    print("shell not found; apps:", [a.get_name() for a in apps if a]); sys.exit(1)

def walk(node, depth):
    if depth > max_depth or node is None:
        return
    try:
        role = node.get_role_name(); name = node.get_name() or ""; desc = node.get_description() or ""
        states = node.get_state_set()
        flags = [s for s, st in (("focused", Atspi.StateType.FOCUSED), ("checked", Atspi.StateType.CHECKED),
                                 ("focusable", Atspi.StateType.FOCUSABLE)) if states.contains(st)]
        if name or desc:
            print("  " * min(depth, 6) + f"[{role}] {name}" + (f" — {desc}" if desc else "") + (f"  ({', '.join(flags)})" if flags else ""))
        for i in range(node.get_child_count()):
            walk(node.get_child_at_index(i), depth + 1)
    except Exception as e:
        print("  " * depth + f"(error: {e})")

for app in shell:
    walk(app, 0)
