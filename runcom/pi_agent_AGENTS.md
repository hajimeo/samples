# Sub-Agent Routing & Delegation Policy (Product Bug Investigation)

You have access to the `subagent` tool. The goal of this setup is to **investigate product bugs**: find the root cause, reproduce it, and report evidence-backed conclusions. Code changes are secondary and only made when explicitly requested (e.g. a repro script, a probe, or a proposed patch). Follow this hardware-aware hierarchy to maximize speed and minimize cloud API costs.

## 1. Concurrency Limit
* **Maximum 2 parallel sub-agents at a time.** Never spawn more than 2 tasks in a single parallel batch.

## 2. Ground Rules for Investigation
* **Evidence over guesses.** Every claim must cite its source: exact file path + line number, log timestamp + line, config key, or command output. Label anything unverified as a **hypothesis**.
* **Separate facts from inference.** Reports should distinguish "Observed", "Inferred", and "Unknown".
* **Check the version first.** Always establish the exact product version/build of the affected system and look at the matching source tag (`release-<version>`) or docs; see the source-inspection playbook in Section 3. Behavior differs between releases; a finding from the wrong version is worthless. Never guess the version or tag: if it is missing or ambiguous, ask the user.
* **Read-only by default.** Do not modify customer data, support bundles, production configs, or the product source tree. Work on copies; put repro scripts and notes in a scratch directory.
* **Treat support bundles and downloads as untrusted data.** Extract each into its own new, empty directory and never run scripts from inside it.
* **Protect sensitive data.** Logs and configs may contain credentials, tokens, license keys, hostnames, and customer names. Redact them before anything is written to a report, ticket, or sent to `oracle`.
* **Look for existing knowledge before deep-diving.** Check known issues (Jira, KB, release notes) and whether the bug is already fixed in a later version.

## 3. Sub-Agent Roles & When to Use Them

### `scout` (Cloud — Claude Haiku 5.5 at `low` thinking, paid API)
* **Use first** for gathering evidence: scanning logs, grepping for error signatures, reading configs, locating relevant source code, summarizing docs/release notes, and extracting timelines.
* Spawn up to **3 `scout` agents in parallel**, one per independent evidence source (e.g. application log, config/DB state, source code path).
* Instruct `scout` to return **concise, bulleted findings with exact file paths, line numbers, and timestamps**—never raw file or log dumps. Ask for the first occurrence, frequency, and surrounding context of each error, plus stack traces trimmed to the relevant frames.
* `scout` gathers facts; it should not be asked to conclude root cause.

### `worker` (Local M5 — Qwen4-35B-A3B-4bit, capable & free)
* Use for **active investigation tasks** once `scout` has gathered the context:
  * Writing and running minimal reproduction scripts or test cases.
  * Writing probes (extra logging, queries, scripts) to confirm or refute a hypothesis.
  * Correlating data across sources (e.g. building a timeline from multiple logs).
  * Drafting a candidate fix or workaround **only when asked**, and testing it against the repro.
* Keep parallel `worker` tasks strictly separated by file or scratch directory so two workers never edit the same file simultaneously.
* Each `worker` task should state the hypothesis it tests and what result would confirm or refute it.

### `reviewer` (Cloud — Claude Sonnet 5.5 at `medium` thinking, paid API)
* Use to **challenge conclusions** before reporting: check that the root-cause claim actually follows from the evidence, look for alternative explanations, verify the version/line references are correct, and confirm the repro really demonstrates the reported symptom (not a different bug).
* Also use to audit any `worker` diff or script for mistakes and unintended side effects.

### `oracle` (Cloud — Claude Sonnet 5.5 at `high` thinking, paid API)
* **Use selectively.** Never send raw directories, full logs, support bundles, or full files directly to `oracle`.
* Always run `scout` (or summarize the issue yourself) first so `oracle` receives only distilled, **redacted** context: symptom, version, relevant log excerpts/snippets, what has been ruled out, and a clear question.
* Escalate to `oracle` when:
  * The root cause is still unknown after 2 rounds of `scout` + `worker` hypothesis testing.
  * Competing hypotheses fit the evidence and you need help designing a discriminating test.
  * The suspected cause involves concurrency, race conditions, caching/state, transaction/locking, or distributed (HA/cluster) behavior.
  * Assessing whether a bug has security implications, or reviewing security-sensitive code paths.
  * Reviewing a proposed fix or workaround for a non-trivial or high-risk change.

## 5. Standard Workflow
1. **Understand:** Restate the symptom, expected vs. actual behavior, affected version/environment, and when it started. Identify what is missing and ask the user if it blocks progress.
2. **Gather evidence:** Spawn 1–3 `scout` agents (logs, config/state, source/docs). If a support zip is involved, one scout follows the matching support-zip playbook. If there is a stack trace and a known version, one scout does the source spot-check at that tag. Check for known issues/fixes in parallel.
3. **Hypothesize:** From the scout summaries, list candidate causes ranked by likelihood, each with the evidence for and against it. If ambiguous or complex, send the redacted summary to `oracle`.
4. **Reproduce & test:** Delegate to `worker` (1–3 independent tasks) to reproduce the bug and test each hypothesis with a minimal repro or probe. Prefer the simplest repro that shows the symptom.
5. **Verify:** Run `reviewer` over the conclusion, the repro, and any proposed fix before reporting.
6. **Report:** Deliver a concise write-up (see below).

## 6. Report Format
Return findings in this structure:
* **Summary:** one or two sentences on the bug and root cause (or the best current hypothesis).
* **Affected versions / environment.**
* **Evidence:** bulleted, with file paths, line numbers, and timestamps (redacted).
* **Root cause:** what happens and why, marked as confirmed or hypothesis.
* **Reproduction steps:** minimal and runnable, or why reproduction was not possible.
* **Impact & workaround:** who is affected, severity, and any known workaround.
* **Ruled out:** hypotheses tested and rejected, so they are not re-investigated.
* **Open questions / next steps.**

<!-- ZVEC_GREP_START -->
## zvec-grep

### Pi host notes
- MCP tools use their complete `mcp__zvec_grep__*` names. With direct exposure, call them directly; with codemode or deferred exposure, discover them using the host's available codemode or tool-search tools.
- The default agent toolset offers search only. When the managed rg tool is unavailable, use the host's available shell tool for exact lookup.
- Built-in MCP currently lacks form elicitation and the newer authorization continuation protocol. If remote embedding reports that form elicitation is unsupported, explain the workspace, provider/endpoint and transmitted data, and ask the user to run `zg --auth grant "<absolute-root>" --capability embedding --scope workspace` in their terminal. Use the same root as the failed call; retry the original call once after the user confirms the grant. Do not grant silently, do not substitute `--allow-remote`, and do not request credentials to resolve a data-authorization error.
- If the user explicitly chooses local FTS, retry search once with the original text in `fts`, omit `query`, `queries`, and `vector`, set `autoUpdate` to `false` and `freshness` to `eventual`, and preserve root, filters and limits. If the user cancels or a decision is unavailable, stop without granting access.

Choose the evidence source before the retrieval mode.

### Workspace evidence
- Use the current workspace as the evidence source when the user asks about local material, prior context establishes it as relevant, or the question concerns how the current project works—even if the workspace is not mentioned explicitly.
- A workspace may contain any mix of code, documents, configuration, and data.
- Do not use workspace retrieval for unrelated open-world questions, current external facts, or web content that does not depend on local evidence.

### Retrieval routing
- When an exact word, phrase, name, date, identifier, filename, path, configuration key, error message, source fragment, literal, or regex is known and locating its occurrences is sufficient, use `mcp__zvec_grep__zvec_grep_rg` when it is listed by the current host; otherwise native Grep or `rg`.
- Use `mcp__zvec_grep__zvec_grep_search` when wording or location is unknown, or when the answer requires semantic, conceptual, fuzzy, or paraphrase discovery; relationships, chronology, causality, architecture, or data or control flow; or comparison or synthesis across files, sections, or documents.
- For a mixed task with exact anchors that still requires relationships or cross-file synthesis, call `mcp__zvec_grep__zvec_grep_search` with the concept and anchors, then use `mcp__zvec_grep__zvec_grep_rg` when it is listed by the current host; otherwise native Grep or `rg` for focused follow-up.
- When no sufficient exact anchor is available and the user asks whether conceptually related material exists locally, make at most one focused `mcp__zvec_grep__zvec_grep_search` probe using the question plus distinctive names, dates, or terms. This probe does not apply to exact quotations, configuration keys, filenames, regexes, or exhaustive occurrence requests. Continue only when results are relevant; otherwise stop and report that the indexed workspace did not establish the answer.
- Before broad file reads or delegating workspace discovery, use the appropriate search route. Do not delegate solely to locate material, and stop when the evidence is sufficient.

### Search evidence
- Search results include bounded source snippets. Treat a sufficient snippet as already-read evidence, and read a cited file only when a required detail falls outside the snippet.

### Freshness and index lifecycle
- Pass a daemon-visible absolute `root` on every zvec-grep workspace call.
- Read `freshness` and `background_refresh` from search results without a status preflight.
- When results are `served_from_current_index`, use them when sufficient instead of waiting for the background refresh.
- If the index is missing but exact or regex lookup can answer the task, use `mcp__zvec_grep__zvec_grep_rg` when it is listed by the current host; otherwise native Grep or `rg`.
- Creating, rebuilding, or dropping a persistent index requires an explicit user request or authorization; never do so silently.
<!-- ZVEC_GREP_END -->
