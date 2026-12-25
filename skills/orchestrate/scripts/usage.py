"""Tokens spent by helpers in a Claude Code session.

Usage: python3 usage.py <session-directory>
The directory is ~/.claude/projects/<project>/<session-id> and holds subagents/*.jsonl.
raw = all tokens; equiv = input-token equivalents (output x5, cache write x1.25, cache read x0.1).
"""
import json
import sys
from pathlib import Path


def usage_of(transcript: Path) -> tuple[int, float]:
    # A message is written once per content block: keep the last usage for each id.
    messages: dict[str, dict] = {}
    for line in transcript.read_text(encoding="utf-8").splitlines():
        try:
            message = json.loads(line).get("message")
        except (ValueError, AttributeError):
            continue
        if isinstance(message, dict) and message.get("usage"):
            messages[message.get("id", str(len(messages)))] = message["usage"]
    raw, equiv = 0, 0.0
    for usage in messages.values():
        fresh = usage.get("input_tokens", 0)
        output = usage.get("output_tokens", 0)
        written = usage.get("cache_creation_input_tokens", 0)
        read = usage.get("cache_read_input_tokens", 0)
        raw += fresh + output + written + read
        equiv += fresh + 5 * output + 1.25 * written + 0.1 * read
    return raw, equiv


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    transcripts = sorted(Path(sys.argv[1]).glob("subagents/*.jsonl"))
    if not transcripts:
        sys.exit(f"no helper transcripts in {Path(sys.argv[1]) / 'subagents'}")
    total_raw, total_equiv, count = 0, 0.0, 0
    for transcript in transcripts:
        meta = transcript.with_suffix(".meta.json")
        kind = json.loads(meta.read_text(encoding="utf-8")).get("agentType", "?") if meta.is_file() else "?"
        raw, equiv = usage_of(transcript)
        print(kind, transcript.stem, raw, round(equiv))
        total_raw, total_equiv, count = total_raw + raw, total_equiv + equiv, count + 1
    print("helpers", count, "raw", total_raw, "equiv", round(total_equiv))


if __name__ == "__main__":
    main()
