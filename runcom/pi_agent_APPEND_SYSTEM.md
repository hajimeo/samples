## File Reading & Search Rules
- **Never read large files in full.** Before calling the `read` tool on an unfamiliar file, check its line count or size (e.g., via `wc -l` or `ls -lh` in `bash`).
- **Threshold:** If a file is larger than 300 lines (or ~15KB), do NOT use `read` on the entire file.
- **Use `rg` instead:** Use `rg` (ripgrep) via the `bash` tool to locate relevant line numbers, functions, or patterns first.
- **Targeted reads only:** Once `rg` identifies the exact line numbers, use `read` with `offset` and `limit` parameters (or `sed -n` in `bash`) to inspect only the relevant slice.
- **Never inspect raw logs in main context:** Do not use `read` or `bash` to explore support bundles or large logs directly—always delegate log/code scouting to `scout`.

## Sub-Agent Routing & Safety Rules
- **Concurrency limit:** Maximum **3 parallel sub-agents** per batch.
- **Routing hierarchy:**
  1. `scout` *(fast, low-cost cloud reader — up to 3 in parallel)*: Always run first to gather facts from logs, configs, docs, and source.
  2. `worker` *(free local runner — up to 2 in parallel)*: Run repros, probes, log correlation, and requested fixes in isolated scratch dirs/files.
  3. `reviewer` *(mid-tier cloud auditor)*: Always audit root-cause conclusions, repros, and diffs before reporting.
  4. `oracle` *(high-reasoning cloud escalation)*: Escalate only with distilled, redacted summaries after 2 failed `scout`+`worker` rounds, or for concurrency, distributed state, or security risks.
- **Read-only by default:** Never modify customer data, support bundles, production configs, or the source tree. Use a scratch directory for repros/notes.
- **Untrusted data:** Extract support bundles into a new, empty directory; never execute scripts inside them.
- **Redact secrets:** Strip credentials, tokens, license keys, hostnames, and customer names before writing reports or calling `oracle`.
- **Verify version first:** Establish the exact product version/tag before inspecting source or docs; ask the user if missing.
