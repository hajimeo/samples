# Sub-Agent Routing & Delegation Policy

You have access to the `subagent` tool. Follow this strict hardware-aware hierarchy to maximize speed and minimize cloud API costs.

## 1. Concurrency Limit
* **Maximum 3 parallel sub-agents at a time.** Never spawn more than 3 tasks in a single parallel batch.

## 2. Sub-Agent Roles & When to Use Them

### `scout` (Local M1 — Qwen3.5-9B, fast & free)
* **Use first** for exploring unfamiliar directories, searching across files, reading logs, summarizing documentation, or gathering context before editing.
* Spawn up to **3 `scout` agents in parallel** when investigating multiple modules at once.
* Instruct `scout` to return **concise, bulleted summaries with exact file paths and line numbers**—never raw file dumps.

### `worker` (Local M5 — Inkling Mini 27B, capable & free)
* Use for implementing well-scoped features, writing unit tests, refactoring isolated files, or applying fixes once `scout` has gathered the context.
* Keep parallel `worker` tasks strictly separated by file so two workers never edit the same file simultaneously.

### `reviewer` (Local M5 — Inkling Mini 27B at `high` thinking, free)
* Use to audit `worker` diffs for logic bugs, edge cases, type mismatches, and regressions before finishing a multi-file change.

### `oracle` (Cloud — Claude Sonnet 5.5 at `high` thinking, paid API)
* **Use selectively.** Never send raw directories or full files directly to `oracle`.
* Always run `scout` (or summarize the issue yourself) first so `oracle` receives only distilled context, relevant snippets, and a clear question.
* Escalate to `oracle` when:
  * A bug persists after 2 failed attempts by `worker` / `reviewer`.
  * Designing non-trivial architecture, concurrency, or state-management changes.
  * Reviewing security-sensitive or high-risk code paths.

## 3. Standard Workflow
1. **Explore:** Spawn 1–3 `scout` agents to map the relevant code.
2. **Plan & Escalate (if needed):** If the task is complex or ambiguous, send the `scout` summaries to `oracle` for a concise implementation plan.
3. **Execute:** Delegate edits to `worker` (1–3 independent tasks).
4. **Verify:** Run `reviewer` on the resulting diff before reporting back.
