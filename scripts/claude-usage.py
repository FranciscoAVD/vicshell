#!/usr/bin/env python3
"""Claude Code model and token usage, as one JSON object on stdout, for the
bar's AI widget (config/ClaudeInfo.qml). Reads only local files; no network.

- Tokens per day of this week (local time; the week starts on Monday, or
  on Sunday with --week-start sunday), the week's total, and the week per
  model, from Claude Code's transcripts (~/.claude/projects/*/*.jsonl).
- The model of the newest reply, and settings.json's model if one is set.
- The plan name from Claude Code's login (not the token).

CLAUDE_CONFIG_DIR overrides ~/.claude, as in Claude Code.
"""

import json
import os
import sys
from datetime import datetime, timedelta

CLAUDE_DIR = os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude")


def empty():
    return {"input": 0, "output": 0, "cacheWrite": 0, "cacheRead": 0}


def add(totals, usage):
    totals["input"] += usage.get("input_tokens") or 0
    totals["output"] += usage.get("output_tokens") or 0
    totals["cacheWrite"] += usage.get("cache_creation_input_tokens") or 0
    totals["cacheRead"] += usage.get("cache_read_input_tokens") or 0


def tokens(sunday_first):
    today = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)
    today_index = (today.weekday() + 1) % 7 if sunday_first else today.weekday()
    first = today - timedelta(days=today_index)
    week_start = first.timestamp()
    days = [empty() for _ in range(7)]  # from the week's first day
    week = empty()
    models = {}
    latest = (0, "")
    seen = set()

    for root, _, files in os.walk(os.path.join(CLAUDE_DIR, "projects")):
        for name in files:
            path = os.path.join(root, name)
            # Files untouched this week hold no usage for it. (Without any
            # use this week the model then shows as the default.)
            if not name.endswith(".jsonl") or os.path.getmtime(path) < week_start:
                continue
            with open(path, encoding="utf-8", errors="replace") as f:
                for line in f:
                    if '"usage"' not in line:
                        continue
                    try:
                        entry = json.loads(line)
                    except ValueError:
                        continue
                    message = entry.get("message")
                    if entry.get("type") != "assistant" or not isinstance(message, dict):
                        continue
                    usage, model = message.get("usage"), message.get("model") or ""
                    if not usage or model == "<synthetic>":
                        continue
                    # A streamed reply is logged once per content block.
                    key = (message.get("id"), entry.get("requestId"))
                    if key in seen:
                        continue
                    seen.add(key)
                    try:
                        at = datetime.fromisoformat(entry["timestamp"].replace("Z", "+00:00")).timestamp()
                    except (KeyError, ValueError):
                        continue
                    if at > latest[0]:
                        latest = (at, model)
                    if at < week_start:
                        continue
                    day = (datetime.fromtimestamp(at).date() - first.date()).days
                    if 0 <= day < 7:
                        add(days[day], usage)
                        add(week, usage)
                        add(models.setdefault(model, empty()), usage)

    return days, today_index, week, models, latest


def read_json(*parts):
    try:
        with open(os.path.join(CLAUDE_DIR, *parts)) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def main():
    sunday_first = "--week-start" in sys.argv and sys.argv[sys.argv.index("--week-start") + 1:][:1] == ["sunday"]
    days, today, week, models, (latest_at, latest_model) = tokens(sunday_first)
    oauth = read_json(".credentials.json").get("claudeAiOauth") or {}
    json.dump({
        "configuredModel": read_json("settings.json").get("model") or "",
        "latestModel": latest_model,
        "latestAt": int(latest_at * 1000),
        "subscription": oauth.get("subscriptionType") or "",
        "days": days,       # this week, from its first day
        "today": today,     # index into days
        "week": week,
        "models": models,   # this week
    }, sys.stdout)


if __name__ == "__main__":
    main()
