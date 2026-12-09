---
name: pr-review
description: Review a pull request with a three-model panel, a devil's advocate and a final judge, reporting only proven P0/P1 findings. Use when asked to review a PR or re-review one after new pushes.
---

# PR review

The goal is a short review that lists only real, proven P0 and P1 problems, each with a concrete fix. A teammate should be able to act on every finding without asking a follow-up question.

## The team

1. **Reviewers.** Fable 5.2 (`claude-fable-5-2`), Gemini 4 Neon (`gemini-4-neon`) and GPT-6.2 Astra (`gpt-6.2-astra`, max reasoning effort) each run the `ponytail-review` skill on their own, in parallel. Independent reviews catch more than one anchored review. If a model is unavailable, say so in the review.
2. **Devil's advocate.** One agent takes the merged findings and tries to disprove each one against the code. It keeps only the findings it cannot break.
3. **Final judge.** The thread's own model reads the surviving findings and the advocate's verdicts, settles disagreements, sets the severity, and writes the review.

## Scope

- On a repeat review, review only the delta when the last review comment on the PR names its SHA, that SHA is an ancestor of HEAD, and no merge commits follow it. Otherwise, or when asked, review in full.
- Either way, re-check every earlier P0/P1 finding.
- End every review comment with `Reviewed at <HEAD SHA>` so the next review can find its delta.

## What counts as a finding

- **Severity.** P0: breaks production, loses data or money, or opens a security hole. P1: a real bug a user can hit, or a design flaw that makes the next change costly. Report P0 and P1 only.
- **Proven.** Back each finding with an empirical fact (file and line, the diff, a failing test, a command's output, the docs) or with reasoning that walks from the code to the failure. Drop anything you can't back up.
- **Reachable.** Drop findings that need inputs or states no real caller produces. To keep one, name the caller that hits it.
- **Fixable.** Name the rule it breaks and the concrete change that fixes it. Drop fixes that add abstraction, indirection or config.

## What to look for

- Complexity that should not be there: the PR should take the simplest approach and avoid setups that won't scale.
- *Clean Code*, checkable from the diff: names that hide intent; functions that do more than one thing or mix levels of abstraction; boolean flag arguments; hidden side effects; duplicated logic; swallowed errors; comments that explain *what* instead of *why*.
- *Clean Architecture*, checkable from the imports:
  - **No cycles:** prove one by listing the import chain; split it.
  - **Dependencies point inward:** business logic never imports framework, database, UI or transport code.
  - **One reason to change per module:** a feature change touches one module, and modules talk through their public entry point, never another module's internals.
- One-line functions or abstractions that are only syntactic sugar.
- Magic strings and numbers that should be named constants.

## Writing the comment

Write like a teammate: plain words, short sentences, severity stated, no praise padding.

## Responding to review comments on your own PR

1. Fetch every unresolved comment on the PR, human and bot.
2. Triage each as valid, false positive, overengineered, or unreachable edge case. Human and bot reviewers both overreach.
3. Fix the valid P0 and P1 items with the smallest change that works.
4. Reply on each thread in one or two sentences: what changed, or why it stays.
