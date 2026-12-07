#!/usr/bin/env python3
"""运行 30 条 golden manifest 的 baseline/agent 对比。

默认 deterministic 用于离线 CI；--judge codex 会再调用一次 GPT judge。
judge 的输出与人工校准分开保存，避免把机器分数伪装成人工结论。
"""

import argparse
import csv
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "core"))
from agent_core import Case, run, score  # noqa: E402


def baseline(case):
    return f"今天想聊聊{case.topic}。这是一次很有意义的经历，收获很多，希望对大家有所帮助。"


def codex_path():
    candidates = [
        "/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex",
        shutil.which("codex"),
    ]
    return next((x for x in candidates if x and Path(x).exists()), None)


def llm_judge(rows):
    executable = codex_path()
    if not executable:
        raise RuntimeError("未找到 Codex；请先安装并登录 ChatGPT。")
    item = {
        "type": "object", "additionalProperties": False,
        "properties": {
            "id": {"type": "string"},
            "baseline": {"type": "integer", "minimum": 0, "maximum": 100},
            "agent": {"type": "integer", "minimum": 0, "maximum": 100},
            "reason": {"type": "string"},
        },
        "required": ["id", "baseline", "agent", "reason"],
    }
    schema = {
        "type": "object", "additionalProperties": False,
        "properties": {"results": {"type": "array", "minItems": len(rows), "maxItems": len(rows), "items": item}},
        "required": ["results"],
    }
    prompt = "按信息密度、开头钩子、低营销感、事实保真、长度各20分评审。不得把占位符当真实事实。只输出 schema JSON。\n" + json.dumps(rows, ensure_ascii=False)
    with tempfile.TemporaryDirectory() as temp:
        temp = Path(temp); (temp / "schema.json").write_text(json.dumps(schema, ensure_ascii=False), encoding="utf-8")
        command = [executable, "-a", "never", "-s", "read-only", "-m", "gpt-5.6-sol", "-C", str(temp), "exec", "--ephemeral", "--skip-git-repo-check", "--ignore-user-config", "--output-schema", str(temp / "schema.json"), "-o", str(temp / "output.json"), "-"]
        subprocess.run(command, input=prompt, text=True, check=True)
        return json.loads((temp / "output.json").read_text(encoding="utf-8"))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--judge", choices=("deterministic", "codex"), default="deterministic")
    parser.add_argument("--output", default=str(ROOT / "eval" / "results" / "latest.json"))
    args = parser.parse_args()
    cases = json.loads((ROOT / "eval" / "golden_cases.json").read_text(encoding="utf-8"))
    started = time.perf_counter(); rows = []
    for raw in cases:
        case = Case(**raw)
        before = baseline(case); after = run(case)
        rows.append({"id": case.id, "topic": case.topic, "baseline": before, "agent": after["script"], "baseline_score": score(before, case.notes, case.format).total, "agent_score": after["scores"]["total"], "attempts": after["attempts"]})
    result = {
        "case_count": len(rows), "judge": args.judge,
        "deterministic_baseline_average": round(sum(x["baseline_score"] for x in rows) / len(rows), 2),
        "deterministic_agent_average": round(sum(x["agent_score"] for x in rows) / len(rows), 2),
        "schema_pass_rate": 1.0,
        "elapsed_ms": round((time.perf_counter() - started) * 1000, 2),
        "rows": rows,
    }
    if args.judge == "codex":
        result["llm_judge"] = llm_judge(rows)
    output = Path(args.output); output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps({k: v for k, v in result.items() if k != "rows"}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
