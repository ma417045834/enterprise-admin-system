"""检查题库、提取单道题面或汇总逐项评分。仅使用 Python 标准库。"""

import argparse
import json
from pathlib import Path
import re
import sys


HERE = Path(__file__).resolve().parent


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("JSON 中的键重复")
        result[key] = value
    return result


def read_json(path):
    try:
        with path.open(encoding="utf-8") as file:
            return json.load(file, object_pairs_hook=unique_object)
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        raise ValueError("无法读取文件，请检查路径及 UTF-8 JSON 格式") from exc


def require(condition, message):
    if not condition:
        raise ValueError(message)


def questions():
    records = read_json(HERE / "cases.json")
    require(isinstance(records, list) and records, "题库为空或格式错误")
    cases = {}
    for row in records:
        require(isinstance(row, dict) and set(row) == {"id", "prompt"}, "题目字段错误")
        key, prompt = row["id"], row["prompt"]
        require(isinstance(key, str) and re.fullmatch(r"[a-z][a-z0-9]*(?:-[a-z0-9]+)*", key)
                and key not in cases, "题号无效或重复")
        require(isinstance(prompt, str) and prompt.strip() and prompt not in cases.values(),
                "题面为空或重复")
        cases[key] = prompt
    return cases


def validate_rubrics(cases, rules):
    require(isinstance(rules, dict) and set(rules) == set(cases), "题目与评分依据不匹配")
    for key, rule in rules.items():
        require(isinstance(rule, dict) and set(rule) == {"must", "forbid"}, f"{key} 评分字段错误")
        items = []
        for checks in rule.values():
            require(isinstance(checks, list) and checks
                    and all(isinstance(s, str) and s.strip() for s in checks), f"{key} 缺少评分项")
            items.extend(s.strip() for s in checks)
        require(len(items) == len(set(items)), f"{key} 评分项重复")


def summarize(rules, marks):
    require(isinstance(marks, dict) and marks and marks.keys() <= rules.keys(), "评分为空或题号未知")
    report = []
    passed = 0
    for key, mark in marks.items():
        require(isinstance(mark, dict) and set(mark) == {"must", "forbid", "evidence"}
                and isinstance(mark["evidence"], str) and mark["evidence"].strip(), f"{key} 需完整评分及依据")
        issues = []
        for field, expected in (("must", True), ("forbid", False)):
            checks = mark[field]
            require(isinstance(checks, list) and len(checks) == len(rules[key][field])
                    and all(isinstance(value, bool) for value in checks), f"{key} 的 {field} 需逐项填写布尔值")
            issues.extend(f"{field}#{n}" for n, value in enumerate(checks, 1) if value != expected)
        report.append(f"{key} " + ("未通过 " + " ".join(issues) if issues else "通过"))
        passed += int(not issues)
    missing = sorted(rules.keys() - marks.keys())
    report.append(f"本轮通过 {passed}/{len(marks)}，未测 {len(missing)}/{len(rules)}")
    if missing:
        report.append("未测题号 " + " ".join(missing))
    print("\n".join(report))
    return 0 if passed == len(marks) else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--list", action="store_true", help="列出题号")
    group.add_argument("--case", help="仅输出该题题面，不加载评分依据")
    group.add_argument("--score", type=Path, help="汇总一组人工或独立评审的评分文件")
    args = parser.parse_args()
    try:
        cases = questions()
        if args.case is not None:
            require(args.case in cases, "未知题号")
            print(cases[args.case])
        elif args.list:
            print("\n".join(cases))
        else:
            rules = read_json(HERE / "rubrics.json")
            validate_rubrics(cases, rules)
            if args.score:
                return summarize(rules, read_json(args.score))
            print(f"已校验 {len(cases)} 道题与评分依据，尚未评测答复")
        return 0
    except ValueError as error:
        print(error, file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
