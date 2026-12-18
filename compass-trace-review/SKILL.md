---
name: compass-trace-review
description: "Daily review of Organic Compass chat AI traces from PostHog. Finds bugs and hallucinations, opens fix PRs on lifeofpavs/compass, or files GitHub issues. Use when asked to review Compass traces, or by the daily scheduled run."
---

# Compass trace review

Review the last 24h of Compass chat AI traces. For every real problem, open a fix PR or file a
GitHub issue on `lifeofpavs/compass`. Never merge anything.

## 1. Pull the traces

Run the script from this skill's own folder (the one holding this `SKILL.md`), wherever the skill
is installed:

```bash
SKILL_DIR="$(dirname "$(find -L ~/.claude*/skills ~/.agents/skills -maxdepth 2 \
  -path '*/compass-trace-review/SKILL.md' 2>/dev/null | head -1)")"
"$SKILL_DIR/scripts/pull-traces.sh"      # last 24h; pass 48 for 48h
```

It prints the path of a JSONL file, one trace per line:

| Field | Meaning |
|---|---|
| `trace_id`, `session_id`, `created_at` | Ids and time |
| `language` | UI language only. It is **not** the language the user wrote in |
| `latency_s`, `cost_usd`, `error_count` | Whole trace |
| `stop_reasons` | One per chat step. The last one should be `stop` |
| `profile` | `{role, country, region}` of a signed-in stakeholder, or `null` when signed out. Nothing else from the profile is kept |
| `conversation` | User and assistant messages before this answer, each `{role, text}` (the field is `.text`, not `.content`). The last `user` entry is the question |
| `tool_calls` | `{name, args}` for every tool call |
| `tool_results` | `{tool, output}` for every tool result. This is the grounding evidence |
| `answer` | Final text shown to the user |

If there are 0 traces, report "no traces" and stop. Each line can be 100 KB or more, so read one
trace at a time with `jq -c 'select(.trace_id == "...")'`, not the whole file.

If the key is missing or rejected, stop and report it. The key is in the macOS Keychain under
`compass-posthog` (EU, project 212748, `query:read`).

## 2. Review each trace

First read `web/organic_compass/lib/prompts/chat-system.ts`. Its rules are the spec. Then check
each trace:

| Check | Bug when |
|---|---|
| Finished | `answer` is empty, or the last `stop_reasons` entry is not `stop` |
| Errors | `error_count > 0`, or a tool result has `ok: false` for a reason other than a page being unavailable or a URL not being on the allowlist |
| Language | The answer is not in the language of the user's last message |
| Hidden sources | The answer shows a document title, document id, signed R2 URL, score, or the words "corpus", "RAG", "retrieval" or "knowledge base" |
| URLs | A URL in the answer was not returned by a successful `fetchPage` or `searchWebMaterials` call. Or `fetchPage` content was used and the "Used URLs" section is missing |
| Hallucination | See below |
| Slow or costly | `latency_s > 30` or an outlier `cost_usd`. Report it; don't fix it |

**Hallucination check.** List every specific claim in the answer: organisation or certifying-body
names, regulation and article numbers, prices, quantities, thresholds, dates, deadlines,
statistics, organism names, and contacts. Each one must appear in `tool_results`, in the
conversation, or in the authoritative blocks of the system prompt (Spain-only rules, Regional
Knowledge Hubs). Settled principles and general agronomy that the prompt allows from knowledge are
fine. Also flag a claim when a tool result says something different. Quote the unsupported claim
and say what the evidence says instead, or that there is no evidence.

**Profile.** A signed-in user's answer is shaped by their stakeholder profile (see
`renderStakeholderContext` in `chat-system.ts`). When `profile` is not null, an answer that applies
national or regional rules for the profile country, or the climate of the profile region, without the
user naming it follows the profile rule and is not a bug. It is a bug only when the answer repeats
the profile back ("since you are a farmer in…") or when a country named in the question was
overridden by the profile.

Before calling something a bug, check that master has not already fixed it:
`git log origin/master --since=<created_at>` on the files involved.

## 3. Group and deduplicate

Group findings by root cause, not by trace. One cause gets one issue or PR, listing all its traces.
Search for an existing open item before creating one:

```bash
gh issue list -R lifeofpavs/compass --label trace-review --state all --search "<key words>"
gh pr list -R lifeofpavs/compass --state open --search "<key words>"
```

If one exists, add a comment with the new trace links instead of opening another.

## 4. Act on each cause

**Open a fix PR** when the cause is clear in the code or the prompt and the fix is small and safe.
There is no daily cap.

1. `git fetch origin && git worktree add ~/.t3/worktrees/compass/trace-fix-<slug> -b fix/trace-<slug> origin/master`
2. Make the smallest change that fixes the cause. Prompt rules belong in `lib/prompts/chat-system.ts`.
   Source hiding belongs in `lib/rag/chat-tool-output.ts`.
3. For a behaviour fix, add the failing question as a case in
   `web/organic_compass/scripts/eval/fixtures/behaviour.json`. Run it with
   `pnpm eval:run -- --fixture scripts/eval/fixtures/behaviour.json --ids <id>` if the env allows,
   otherwise say in the PR that it was not run.
4. Run `pnpm install`, `pnpm check-types` and `pnpm lint-ci`, then fix anything that fails.
5. Commit as Conventional Commits, for example `fix(chat): ...`. Push, then open the PR with the
   `visual-pr` skill. Link the traces and add the `trace-review` label.
6. Never merge. Hand PR watching to a new small-model T3 thread, as the global rules say.

**File an issue** when the cause is unclear, the fix is large or risky, or it needs a product
decision (slow or costly answers always go here). Use the labels `bug` and `trace-review`. The body
covers what happened, the expected behaviour, the suspected cause and its files, and the trace
links.

Trace link: `https://eu.posthog.com/project/212748/ai-observability/traces/<trace_id>`

Privacy: quote only the part of the user's question that you need. Never include distinct ids,
session ids or profile values in an issue or PR.

## 5. Report

End with one short table: traces reviewed, then one row per cause with the check, trace count, and
the action taken (PR, issue, or comment with its link). Add one line on traces that passed.
