#!/usr/bin/env python3
import json, os, glob, hashlib
from datetime import datetime, timedelta
from pathlib import Path
import urllib.request
import subprocess

# --- Configuration ---
OUTPUT_DIR = Path.home() / "Documents/sonatype/ai_memory"
STATE_FILE = OUTPUT_DIR / ".processed_sessions.json"
LOOKBACK_HOURS = 24

# Point to your local Ollama / OpenAI-compatible server or cloud API
LLM_ENDPOINT = os.getenv("DISTILL_API_URL", "http://127.0.0.1:7990/v1/chat/completions")
LLM_API_KEY = os.getenv("DISTILL_API_KEY", "")
LLM_MODEL = os.getenv("DISTILL_MODEL", "Qwen3.5-9B-M")  # Swap for your preferred local or cloud model

SESSION_GLOBS = {
    "pi": str(Path.home() / ".pi/agent/sessions/**/*.jsonl"),
    "claude": str(Path.home() / ".claude/projects/**/*.jsonl"),
    "codex": str(Path.home() / ".codex/sessions/**/*.jsonl"),
}

PROMPT_TEMPLATE = """Analyze this AI coding agent session transcript.
If it contains troubleshooting, debugging, bug fixes, or system configuration steps that reached a resolution, extract a concise Markdown runbook with:
- Clear title
- Symptoms / Error
- Root Cause
- Exact Commands & Fix Steps

If the session was just casual Q&A, brainstorming, or unresolved chatter with no reusable fix, reply with exact text: SKIP

Transcript:
{transcript}
"""


def find_bin(name: str) -> str | None:
    search_dirs = os.environ.get("PATH", "").split(os.pathsep) + [
        "/opt/homebrew/bin",
        "/usr/local/bin",
        "/usr/bin",
    ]
    for directory in search_dirs:
        if not directory:
            continue
        candidate = Path(directory) / name
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return str(candidate)
    return None


def extract_text(jsonl_path: Path, max_chars: int = 24000) -> str:
    lines = []
    with open(jsonl_path, "r", encoding="utf-8", errors="ignore") as f:
        for raw in f:
            try:
                obj = json.loads(raw)
            except json.JSONDecodeError:
                continue
            # Normalize message shapes across Pi, Claude, and Codex JSONL formats
            role = obj.get("role") or obj.get("type") or obj.get("message", {}).get("role")
            content = obj.get("content") or obj.get("message", {}).get("content") or obj.get("text")
            if isinstance(content, list):
                content = " ".join(
                    c.get("text", "") for c in content if isinstance(c, dict) and c.get("type") == "text"
                )
            if role in ("user", "assistant", "message") and isinstance(content, str) and content.strip():
                lines.append(f"[{role}]: {content.strip()[:1500]}")
    text = "\n".join(lines)
    return text[:max_chars]


def summarize(transcript: str) -> str:
    payload = json.dumps({
        "model": LLM_MODEL,
        "messages": [{"role": "user", "content": PROMPT_TEMPLATE.format(transcript=transcript)}],
        "temperature": 0.1
    }).encode("utf-8")
    req = urllib.request.Request(
        LLM_ENDPOINT,
        data=payload,
        headers={"Content-Type": "application/json", "Authorization": f"Bearer {LLM_API_KEY}"}
    )
    with urllib.request.urlopen(req, timeout=120) as resp:
        data = json.loads(resp.read().decode("utf-8"))
        return data["choices"][0]["message"]["content"].strip()


def summarize_local(transcript: str) -> str:
    prompt = PROMPT_TEMPLATE.format(transcript=transcript)
    # Prefer Apple's built-in macOS 27 `fm` CLI, fallback to Homebrew `apfel`
    if fm_bin := find_bin("fm"):
        cmd = [fm_bin, "respond", "--no-stream"]
    elif apfel_bin := find_bin("apfel"):
        cmd = [apfel_bin, "-q"]
    else:
        raise RuntimeError("Neither fm nor apfel found in PATH or standard macOS bin directories")
    # If 'returned non-zero exit status 69', needs to execute 'sudo fm license'
    proc = subprocess.run(
        cmd,
        input=prompt,
        text=True,
        capture_output=True,
        timeout=90,
        check=True,
    )
    return proc.stdout.strip()


def main():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    state = json.loads(STATE_FILE.read_text()) if STATE_FILE.exists() else {}
    cutoff = datetime.now() - timedelta(hours=LOOKBACK_HOURS)
    print(f"Scanning sessions modified since {cutoff:%Y-%m-%d %H:%M}...", flush=True)
    scanned = saved = skipped = 0

    for agent, pattern in SESSION_GLOBS.items():
        files = glob.glob(pattern, recursive=True)
        print(f"[{agent}] Found {len(files)} total session files", flush=True)
        for path_str in glob.glob(pattern, recursive=True):
            path = Path(path_str)
            mtime = datetime.fromtimestamp(path.stat().st_mtime)
            if mtime < cutoff:
                continue
            scanned += 1
            file_hash = hashlib.md5(f"{path}:{mtime.timestamp()}".encode()).hexdigest()
            if state.get(path_str) == file_hash:
                print(f"  - {path.name}: already processed", flush=True)
                continue

            transcript = extract_text(path)
            if len(transcript) < 400:
                print(f"  - {path.name}: too short ({len(transcript)} chars), skipping", flush=True)
                state[path_str] = file_hash
                skipped += 1
                continue

            # If LLM_ENDPOINT is not empty, use remote summarization; otherwise, try local summarization with fm or apfel
            if len(LLM_ENDPOINT) > 0:
                result = summarize(transcript)
            elif find_bin("fm") or find_bin("apfel"):
                result = summarize_local(transcript)
            else:
                raise RuntimeError("Neither fm nor apfel found; cannot summarize locally. Please set DISTILL_API_URL and DISTILL_API_KEY for remote summarization.")
            if result and not result.startswith("SKIP"):
                date_str = mtime.strftime("%Y-%m-%d")
                out_file = OUTPUT_DIR / f"{date_str}_{agent}_{path.stem[:12]}.md"
                header = f"---\ndate: {date_str}\nsource_agent: {agent}\nsource_session: {path.name}\n---\n\n"
                out_file.write_text(header + result + "\n", encoding="utf-8")

            state[path_str] = file_hash

    STATE_FILE.write_text(json.dumps(state, indent=2))


if __name__ == "__main__":
    main()
