#!/usr/bin/env python3
"""Zero-dependency yesterday token counter for Claude Code and Codex CLI."""

import json
import os
import sys
from datetime import datetime, timedelta
from pathlib import Path


def is_target_date(ts: str | None, target_date) -> bool:
    if not ts:
        return False
    try:
        dt = datetime.fromisoformat(ts.replace("Z", "+00:00"))
        return dt.astimezone().date() == target_date
    except ValueError:
        return False


def claude_usage(target_date) -> dict[str, int]:
    root = Path.home() / ".claude" / "projects"
    totals = {"input": 0, "output": 0, "cache_write": 0, "cache_read": 0}
    if not root.exists():
        return totals

    # Deduplicate streaming chunks that share (message.id, requestId)
    seen: dict[tuple[str, str], dict[str, int]] = {}
    fallback_rows: list[dict[str, int]] = []

    for path in root.rglob("*.jsonl"):
        try:
            with path.open("r", encoding="utf-8", errors="ignore") as f:
                for line in f:
                    if '"usage"' not in line:
                        continue
                    try:
                        ev = json.loads(line)
                    except json.JSONDecodeError:
                        continue
                    if ev.get("type") != "assistant" or not is_target_date(ev.get("timestamp"), target_date):
                        continue
                    msg = ev.get("message") or {}
                    usage = msg.get("usage")
                    if not isinstance(usage, dict):
                        continue

                    row = {
                        "input": int(usage.get("input_tokens") or 0),
                        "output": int(usage.get("output_tokens") or 0),
                        "cache_write": int(usage.get("cache_creation_input_tokens") or 0),
                        "cache_read": int(usage.get("cache_read_input_tokens") or 0),
                    }
                    key = (msg.get("id") or "", ev.get("requestId") or "")
                    if key[0] or key[1]:
                        prev = seen.get(key)
                        if prev is None or sum(row.values()) > sum(prev.values()):
                            seen[key] = row
                    else:
                        fallback_rows.append(row)
        except OSError:
            continue

    for row in [*seen.values(), *fallback_rows]:
        for k in totals:
            totals[k] += row[k]
    return totals


def codex_usage(target_date) -> dict[str, int]:
    codex_home = Path(os.environ.get("CODEX_HOME", Path.home() / ".codex"))
    totals = {"input": 0, "cached_input": 0, "output": 0}
    if not codex_home.exists():
        return totals

    for sub in ("sessions", "archived_sessions"):
        base = codex_home / sub
        if not base.exists():
            continue
        for path in base.rglob("*.jsonl"):
            prev_cum = {"input": 0, "cached_input": 0, "output": 0}
            try:
                with path.open("r", encoding="utf-8", errors="ignore") as f:
                    for line in f:
                        if '"token_count"' not in line:
                            continue
                        try:
                            ev = json.loads(line)
                        except json.JSONDecodeError:
                            continue
                        payload = ev.get("payload") or {}
                        if payload.get("type") != "token_count":
                            continue
                        info = payload.get("info") or {}
                        cum = info.get("total_token_usage")
                        if not isinstance(cum, dict):
                            continue

                        cur = {
                            "input": int(cum.get("input_tokens") or 0),
                            "cached_input": int(cum.get("cached_input_tokens") or 0),
                            "output": int(cum.get("output_tokens") or 0),
                        }
                        # Use monotonic cumulative deltas to avoid rate-limit duplicate events
                        delta = {k: max(0, cur[k] - prev_cum[k]) for k in prev_cum}
                        prev_cum = {k: max(prev_cum[k], cur[k]) for k in prev_cum}

                        if is_target_date(ev.get("timestamp"), target_date):
                            for k in totals:
                                totals[k] += delta[k]
            except OSError:
                continue

    return totals


def main() -> None:
    target_date = datetime.now().astimezone().date() - timedelta(days=1)
    c = claude_usage(target_date)
    x = codex_usage(target_date)

    # Note: in Codex, cached_input is a subset of input_tokens
    claude_total = c["input"] + c["output"] + c["cache_write"] + c["cache_read"]
    codex_total = x["input"] + x["output"]

    result = {
        "date": target_date.isoformat(),
        "claude": {**c, "total": claude_total},
        "codex": {**x, "total": codex_total},
        "combined_total": claude_total + codex_total,
    }

    if "--json" in sys.argv:
        print(json.dumps(result))
    else:
        print(f"Date:   {result['date']}")
        print(
            f"Claude: {claude_total:,} tokens "
            f"(in: {c['input']:,}, out: {c['output']:,}, "
            f"cache_w: {c['cache_write']:,}, cache_r: {c['cache_read']:,})"
        )
        print(
            f"Codex:  {codex_total:,} tokens "
            f"(in: {x['input']:,}, cached_in: {x['cached_input']:,}, out: {x['output']:,})"
        )
        print(f"Total:  {result['combined_total']:,} tokens")


if __name__ == "__main__":
    main()