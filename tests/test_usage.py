import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "skills" / "orchestrate" / "scripts" / "usage.py"


class UsageTests(unittest.TestCase):
    def run_script(self, session: Path) -> subprocess.CompletedProcess:
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(session)], capture_output=True, text=True
        )

    def test_no_transcripts_is_an_error_not_zero_tokens(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            for session in (Path(folder), Path(folder) / "missing"):
                with self.subTest(session=session.name):
                    done = self.run_script(session)
                    self.assertNotEqual(done.returncode, 0)
                    self.assertEqual(done.stdout, "")
                    self.assertIn("no helper transcripts", done.stderr)

    def test_repeated_message_is_counted_once(self) -> None:
        line = json.dumps({"message": {"id": "m1", "usage": {"input_tokens": 10, "output_tokens": 2}}})
        with tempfile.TemporaryDirectory() as folder:
            helpers = Path(folder) / "subagents"
            helpers.mkdir()
            (helpers / "agent-1.jsonl").write_text(f"{line}\n{line}\n", encoding="utf-8")
            done = self.run_script(Path(folder))
        self.assertEqual(done.returncode, 0)
        self.assertIn("helpers 1 raw 12 equiv 20", done.stdout)


if __name__ == "__main__":
    unittest.main()
