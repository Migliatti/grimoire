from pathlib import Path
import shutil
import subprocess
import unittest

GATE = Path(__file__).resolve().parents[1] / ".pi" / "extensions" / "model-routing-output-gate.ts"

# Loads the real extension with a fake host and prints how many corrections it sent.
HARNESS = """
const gate = (await import(process.argv[1])).default;
const on = {}, sent = [];
gate({ on: (name, fn) => (on[name] = fn), appendEntry() {}, sendUserMessage: (m) => sent.push(m) });
const ask = (text) => on.input({ source: "interactive", text });
const answer = (text) => on.message_end({ message: { role: "assistant", content: [{ type: "text", text }] } });
const settle = () => on.agent_settled({}, { hasUI: false });
%s
console.log(sent.length);
"""


def node_runs_typescript() -> bool:
    node = shutil.which("node")
    if not node:
        return False
    done = subprocess.run([node, "-p", "process.features.typescript"], capture_output=True, text=True)
    return done.stdout.strip() in ("strip", "transform")


@unittest.skipUnless(node_runs_typescript(), "needs a Node.js version that runs TypeScript")
class PiOutputGateTests(unittest.TestCase):
    def corrections(self, steps: str) -> int:
        done = subprocess.run(
            ["node", "--input-type=module", "-e", HARNESS % steps, GATE.as_uri()],
            capture_output=True, text=True,
        )
        self.assertEqual(done.returncode, 0, done.stderr)
        return int(done.stdout)

    def test_incomplete_routing_answer_is_corrected_once(self) -> None:
        steps = """
        ask("/skill:model-routing-policy pick a model");
        answer("use the big one"); await settle();
        on.input({ source: "extension", text: sent[0] });
        answer("still incomplete"); await settle();
        """
        self.assertEqual(self.corrections(steps), 1)

    def test_next_prompt_is_not_judged_after_a_run_without_an_answer(self) -> None:
        steps = """
        ask("/skill:model-routing-policy pick a model"); await settle();
        ask("what time is it?"); answer("10:00"); await settle();
        """
        self.assertEqual(self.corrections(steps), 0)


if __name__ == "__main__":
    unittest.main()
