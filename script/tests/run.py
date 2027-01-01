"""Exercise catalogue and training in a temporary Godot user profile."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile


def main():
    godot = sys.argv[1] if len(sys.argv) > 1 else "godot"
    project = Path(__file__).resolve().parents[2]
    with tempfile.TemporaryDirectory(prefix="hd2-tests-") as profile:
        env = dict(os.environ, APPDATA=profile, XDG_DATA_HOME=profile,
                   HOME=profile, HD2_TEST_ROOT=profile)
        result = subprocess.run(
            [godot, "--headless", "--path", str(project),
             "--script", "res://script/tests/warbonds.gd", "--max-fps", "60", "--quit-after", "1800"],
            env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, encoding="utf-8", errors="replace", timeout=60,
        )
        print(result.stdout, end="")
        if result.returncode or "ERROR:" in result.stdout or "PASS:" not in result.stdout:
            sys.exit(1)


if __name__ == "__main__":
    main()
