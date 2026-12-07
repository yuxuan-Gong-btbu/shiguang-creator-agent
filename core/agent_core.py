#!/usr/bin/env python3
"""拾光 Agent Core 的零依赖最小复现。

它不是 Mac UI 的替身，而是用来在 5 分钟内验证：状态机、工具轨迹、
Rubric、自我改写和离线降级确实存在。仅使用 Python 标准库。
"""

from dataclasses import asdict, dataclass
import argparse
import json
import re
from typing import List


@dataclass
class Case:
    id: str
    topic: str
    notes: str
    format: str
    target_date: str = ""
    sources: List[str] = None


@dataclass
class Scores:
    information_density: int
    hook: int
    low_marketing: int
    factuality: int
    length_fit: int

    @property
    def total(self):
        return sum(asdict(self).values())


def score(script: str, notes: str, media_format: str) -> Scores:
    sentences = [x for x in re.split(r"[。！？!?\n]", script) if x.strip()]
    markers = sum(word in script for word in ("时间", "地点", "现场", "步骤", "数据", "观察", "结果", "限制", "因为", "但是"))
    density = min(20, 8 + min(8, markers * 2) + min(4, len(sentences) // 3))
    opening = script.replace("\n", "")[:70]
    hook = min(20, (12 if ("？" in opening or "?" in opening) else 5) + (8 if any(x in opening for x in ("为什么", "究竟", "没想到", "真正", "最难")) else 2))
    marketing = sum(x in script for x in ("震惊", "绝绝子", "必看", "闭眼入", "天花板", "颠覆", "宝子"))
    low_marketing = max(0, 20 - marketing * 5)
    factuality = 20 if notes or "【待补真实事实】" in script else 8
    if "采访了" in script and "采访" not in notes:
        factuality -= 8
    lower, upper = ((180, 900) if media_format == "图文" else (160, 520))
    length_fit = 20 if lower <= len(script) <= upper else max(5, 20 - abs(len(script) - min(max(len(script), lower), upper)) // 15)
    return Scores(density, hook, low_marketing, max(0, factuality), length_fit)


def draft(case: Case) -> str:
    facts = case.notes.strip() or "【待补真实事实】"
    return f"""{case.topic}真正值得回答的问题是什么？

我先不急着下结论，而是把能确认的内容拆成三步：第一，记录时间、地点和任务；第二，只保留亲眼看到或亲手完成的现场细节；第三，区分事实、感受和仍未验证的问题。

目前可以确认的是：{facts}

这条内容不会证明整个行业都如此，它只记录一次具体经历和限制。下一步，我会继续核对官方来源和自己的素材，再决定哪些结论可以留下。"""


def revise(script: str, notes: str) -> str:
    for word in ("震惊", "绝绝子", "必看", "闭眼入", "天花板", "颠覆"):
        script = script.replace(word, "")
    if "？" not in script[:70] and "?" not in script[:70]:
        script = "这件事真正值得回答的问题是什么？\n\n" + script
    if not notes and "【待补真实事实】" not in script:
        script += "\n\n【待补真实事实：仅填写亲眼看到或亲手完成的内容】"
    return script


def run(case: Case, minimum_score: int = 78, maximum_retries: int = 2):
    trace = []
    tools = (
        ("memory.search", "召回账号定位与历史表现"),
        ("notes.search", "召回真实经历备注"),
        ("materials.search", "检索素材元数据"),
        ("official_sources.search", "仅核对人工绑定的官方 HTTPS 来源"),
    )
    for name, detail in tools:
        trace.append({"tool": name, "detail": detail})
    script = draft(case)
    attempts = 0
    scores = score(script, case.notes, case.format)
    while scores.total < minimum_score and attempts < maximum_retries:
        attempts += 1
        script = revise(script, case.notes)
        scores = score(script, case.notes, case.format)
        trace.append({"tool": "local.rewrite", "detail": f"第 {attempts} 次自动改写"})
    trace.append({"tool": "publish_checklist.validate", "detail": "检查事实、来源、占位符与形式"})
    trace.append({"tool": "calendar.schedule", "detail": case.target_date or "待用户确认"})
    return {"id": case.id, "route": "offline_rules", "attempts": attempts, "scores": asdict(scores) | {"total": scores.total}, "script": script, "trace": trace}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--case", help="单条 JSON 输入；缺省时运行内置示例")
    args = parser.parse_args()
    raw = json.loads(args.case) if args.case else {"id": "demo", "topic": "AI 落地观察", "notes": "用户记录了一次公开演示的流程与限制。", "format": "拍摄视频（后期配音）", "sources": []}
    raw.setdefault("sources", [])
    print(json.dumps(run(Case(**raw)), ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
