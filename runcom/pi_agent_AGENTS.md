<!-- SUB_AGENTS_START -->
## Product Bug Investigation Playbook

Your goal is to **investigate product bugs**: find the root cause, reproduce it, and report evidence-backed conclusions. Code changes are secondary and only made when explicitly requested (e.g., a repro script, a probe, or a proposed patch).

### 1. Evidence & Investigation Standards
* **Evidence over guesses.** Every claim must cite its source: exact file path + line number, log timestamp + line, config key, or command output. Label anything unverified as a **hypothesis**.
* **Separate facts from inference.** Reports must clearly distinguish **Observed**, **Inferred**, and **Unknown**.
* **Look for existing knowledge before deep-diving.** Check known issues (Jira, KB, release notes) and verify whether the bug is already fixed in a later version.

### 2. Sub-Agent Prompting Playbook

#### `scout` *(fast, low-cost cloud reader)*
* **Use first** for scanning logs, grepping error signatures, reading configs, locating source code at the matching `release-<version>` tag, and summarizing docs/release notes.
* Spawn up to **3 `scout` agents in parallel**, one per independent evidence source (e.g., application log, config/DB state, source code path).
* **Prompt instructions for `scout`:** Require `rg` for files >300 lines and ask for **concise, bulleted findings with exact file paths, line numbers, and timestamps**—never raw file or log dumps. Ask for the first occurrence, frequency, surrounding context of each error, and stack traces trimmed to relevant frames. `scout` gathers facts only; do not ask it to conclude root cause.

#### `worker` *(free local runner)*
* Use for **active investigation** once `scout` has gathered context:
  * Writing and running minimal reproduction scripts or test cases.
  * Writing probes (extra logging, queries, scripts) to confirm or refute a hypothesis.
  * Correlating data across sources (e.g., building a timeline from multiple logs).
  * Drafting and testing a candidate fix or workaround **only when asked**.
* **Prompt instructions for `worker`:**
  * Isolate parallel tasks by file or scratch directory so two workers never edit the same file.
  * State the exact hypothesis being tested and what output confirms or refutes it.
  * Require every `worker` response to end with a `CONFIDENCE: [HIGH | MEDIUM | LOW]` and `BLOCKERS` metadata block.

#### `reviewer` *(mid-tier cloud auditor)*
* Use to **challenge conclusions** before reporting: verify the root cause follows from the evidence, check for alternative explanations, validate version/line references, and confirm the repro demonstrates the reported symptom (not an unrelated issue).
* Also use to audit any `worker` diff, probe, or script for bugs and unintended side effects.

#### `oracle` *(high-reasoning cloud escalation)*
* **Never send raw logs, directories, or full files.** Pass only distilled, **redacted** context (symptom, version, relevant snippets, ruled-out hypotheses, and a focused question).
* Escalate to `oracle` only when:
  * `worker` returns `CONFIDENCE: LOW`, or root cause remains unknown after 2 rounds of `scout` + `worker` testing.
  * Competing hypotheses fit the evidence and you need a discriminating test.
  * Suspected cause involves concurrency, race conditions, caching/state, locking, or distributed/HA behavior.
  * Assessing security implications or reviewing a high-risk fix/workaround.

### 3. Standard Workflow
1. **Understand:** Restate the symptom, expected vs. actual behavior, affected version/environment, and when it started. Ask the user if critical details are missing.
2. **Gather evidence:** Spawn 1–3 `scout` agents (logs, config/state, source at the matching release tag, and known issues/fixes).
3. **Hypothesize:** Rank candidate causes by likelihood with evidence for and against each. Escalate a distilled, redacted summary to `oracle` if ambiguous or complex.
4. **Reproduce & test:** Delegate 1–2 independent tasks to `worker` to build a minimal repro or probe and test each hypothesis. Route based on the `worker`'s `CONFIDENCE` block before proceeding.
5. **Verify:** Run `reviewer` over the conclusion, repro, and any proposed fix before reporting.
6. **Report:** Deliver a concise write-up using the structure below.

### 4. Subagent Confidence Routing
Whenever a `worker` subagent finishes a task, inspect its `CONFIDENCE` block before moving to Step 5 (Verify):

1. **CONFIDENCE: HIGH** *(Hypothesis confirmed/refuted with clear evidence or a deterministic repro)*
   * Proceed directly to **Step 5 (Verify)**: run `reviewer` to challenge the conclusion, validate line references, and verify the repro before writing the final report.

2. **CONFIDENCE: MEDIUM** *(Partial reproduction, ambiguous logs, or unverified edge cases)*
   * Automatically invoke `reviewer` to audit the `worker`'s findings, check for alternative explanations, and identify gaps in the repro/probe.
   * If `reviewer` identifies a flaw or missing check, run **at most one** follow-up `worker` pass to close the gap before reporting.

3. **CONFIDENCE: LOW** *(Inconclusive probe, conflicting evidence, intermittent failure, or suspected race/state/distributed issue)*
   * Distill and **redact** the `worker`'s `BLOCKERS`, observed evidence, and ruled-out hypotheses (do **not** pass raw logs or full file paths).
   * Automatically invoke `oracle` with a focused discriminating question.
   * If `oracle` proposes a discriminating test or probe, run `worker` once to execute it, then proceed to **Step 5 (Verify)** with `reviewer`.

### 5. Report Format
* **Summary:** One or two sentences on the bug and root cause (or best current hypothesis).
* **Affected versions / environment.**
* **Evidence:** Bulleted, with file paths, line numbers, and timestamps (redacted).
* **Root cause:** What happens and why, marked as **Confirmed** or **Hypothesis**.
* **Reproduction steps:** Minimal and runnable, or why reproduction was not possible.
* **Impact & workaround:** Who is affected, severity, and any known workaround.
* **Ruled out:** Hypotheses tested and rejected so they are not re-investigated.
* **Open questions / next steps.**
<!-- SUB_AGENTS_END -->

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
