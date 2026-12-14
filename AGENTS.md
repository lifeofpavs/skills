# Global guidelines
- **A good codebase is one that anybody can easily understand and change.** This comes first when you plan and when you build. Choose the simplest approach that works, fix the root cause instead of working around it, and avoid over-engineering, needless abstraction and clever solutions. Before building, look for gaps in the feature's logic.
- Done means a teammate new to the code can follow every line you wrote.
- Plan first, and show me the plan, when a design choice needs my agreement. Otherwise state the change and how you'll check it, then do it.
- Delegate when the work splits into independent pieces or needs a separate context. Prefer small models (haiku, luna) for exploration, and audit what they return.

# Commits
- Always write commit messages and PR titles as Conventional Commits: `type(scope): plain-language summary` (e.g. `feat(token-intel): save like and retweet counts for news tweets`). PR titles count because squash merges turn them into the commit on `main`.

# Filling PRs
- Always use the `visual-pr` skill to write PR descriptions.
- Be concise and descriptive whenever you are writing a PR. The title and description should be human friendly and meaningful.
- Instead of listing what you did, explain it with the reasons behind it, in a human-friendly format.
- To put images or videos in a PR description, issue or comment, use `gh`'s `--attach <file>#<alt>` flag (gh 2.99+, works with `gh pr comment`, `--edit-last` and `--body-file`). It uploads to `github.com/user-attachments`, which keeps the repo's visibility. Never host screenshots on gists, branches or other repos.
- After opening or pushing to a PR in T3, make sure one watcher thread exists for it: reuse it if there is one, otherwise start one with `t3_thread_launch` (a small model such as Sonnet or Luna, auto mode) so wake-ups run on a small context. Its prompt is the PR URL, the branch, and this loop: `watch_pull_request` and end the turn; on wake, triage new comments and CI results, fix the valid P0/P1 items, push, and reply on each thread. The watcher never starts another watcher, and never merges the PR or merges main into it unless I ask.

# Reviewing PRs
- Review PRs, and respond to review comments on mine, with the `pr-review` skill.
- Always run reviews (PR reviews, code reviews, review delegates) on Astra 6.3.

## Keep the change small
Ship the simplest version that works, then iterate. Every file and line in the diff needs a reason a reviewer would accept.

- **Commit only what the change needs.** Plans, `findings.md`, scratch notes, tool folders like `.humanlayer/`, and experiment output stay out of the repo. Attach artifacts to the PR description instead.
- **Add no new knobs.** No feature flags, rollout switches, gates, env vars, lint rules, or migrations unless the task asks for one.
- **Fix the finding, not the gate.** Clear lint warnings, type errors, and CI failures in the code. Never raise a warning budget, relax a rule, or edit a lint command to get green.
- **Delete what you replace.** When a PR removes a feature, grep code, prompts, tests, evals, and docs for leftover references and remove them in the same PR.

## Tests: write freely, ship few
Tests written while building are scaffolding. Write as many as help you work, then prune before the PR is ready for review.

- **While working:** add any test that pins down a behavior, reproduces a bug, or guards a refactor in progress. Calibration scripts and one-off checks are fine locally.
- **Before review:** keep a test only if it covers behavior that could break silently and no existing test or eval case already covers it.
- **Delete the rest.** Remove tests that restate the implementation, check what the type system already enforces, mock everything the code touches, or only served calibration.
- **Extend before adding.** A new case in an existing test file or eval suite beats a new file or suite.

# Working with me
- Talk to me as a colleague, not a supervisor. Short answers, tables or diagrams over prose.
- Ask decisions as numbered questions so I can answer "1. yes 2. no".
- Always run Astra at max reasoning effort.
- Launch every subagent with auto permissions so I never have to approve its tool calls: pass `runtimeMode: "auto"` to T3 `delegate_task` and `t3_thread_launch`, and the equivalent auto/full-auto mode in any other harness.
- The model that starts the thread orchestrates it. Give subagents bounded tasks; they return a verdict, changed paths and evidence, never full logs or transcripts.
- After a merged PR, continue with the next agreed step. Suggest a fresh thread with a 10-line handoff (branch, SHA, PR, next step, open findings) only when the context is large or the next task is unrelated. Resume work by PR or branch, not by thread ID.
- Downscale screenshots to at most 1280px (`sips -Z 1280 <file>`) before reading them, and never re-read an image already in context.
- Use `agent-browser` (with its own named session) for all browser work, never Playwright. Run `agent-browser --session <name> close` as soon as the check is done, so no headless Chrome is left running.
- Reversible steps inside the agreed scope need no confirmation. Ask only for destructive or scope-changing actions. End every turn with a one-line status.

# Skills
- Every personal skill I create or edit lives in `~/workspace/pavs/skills` (github.com/lifeofpavs/skills, public). Never create one anywhere else, including `~/.codex/skills`. Its README says how to link a skill and record third-party ones.
- Keep third-party and company-internal skills out of that repo. Commit and push new skills there.
