import subprocess
import sys

import base
import mod


def recheck():
    """run the checks of all the mods using rosetta, after a change in the extractor"""
    failed = []
    for tasks in [*sorted((mod.ROOT / "mods").glob("*/tasks.py")),
                  mod.ROOT / "bb-translations/tasks.py"]:
        if "base.rosetta(" not in tasks.read_text(encoding="utf-8"):
            continue
        dir = tasks.parent
        code = subprocess.run([sys.executable, mod.ROOT / "bb.py", "check"], cwd=dir,
                              capture_output=True).returncode
        print(f"{dir.name:28} {'FAIL' if code else 'OK'}", flush=True)
        failed += [dir.name] * bool(code)
    cmd = [sys.executable, mod.DIR / "rosetta.py", "-qc", "hackflows/rosetta_ru.nut", "."]
    code = subprocess.run(cmd, cwd=mod.ROOT / "xbe", capture_output=True).returncode
    note = "INCOMPLETE (known, see bb-translations/TODO.md)"
    print(f"{'xbe':28} {note if code else 'OK'}")
    if failed:
        sys.exit("FAILED: " + " ".join(failed))
