"""只读核对两份独立的脱敏 CSV。通过仅表示两份证据一致，不能代替实际联调。"""

import argparse
import csv
from datetime import datetime
from pathlib import Path
import re
import sys


HEADERS = {
    "rbac": ("case_id", "status", "visible", "effect"),
    "migration": ("batch", "frozen_at", "part", "count"),
}


class InvalidEvidence(Exception):
    """错误消息仅含固定文本和行号，不回显任何输入值。"""


def label(value):
    if not re.fullmatch(r"[\w.:-]+", value) or value == "-":
        raise InvalidEvidence("标签必须非空，只允许字母、数字、下划线、点、冒号和短横线")
    return value


def permission(case_id, status, visible, effect):
    if not re.fullmatch(r"[1-5][0-9]{2}", status):
        raise InvalidEvidence("HTTP 状态码无效")
    names = [] if visible == "-" else visible.split("|")
    tokens = frozenset(map(label, names))
    if len(names) != len(tokens):
        raise InvalidEvidence("可见项重复")
    return label(case_id), (status, tokens, label(effect))


def manifest(batch, frozen_at, part, count):
    if not re.fullmatch(r"0|[1-9][0-9]*", count):
        raise InvalidEvidence("记录数须为规范的非负整数")
    if not re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}"
                        r"(Z|[+-](?:[01][0-9]|2[0-3]):[0-5][0-9])", frozen_at):
        raise InvalidEvidence("冻结时点须精确到秒且带 Z 或 ±HH:MM 时区")
    try:
        instant = datetime.fromisoformat(frozen_at.replace("Z", "+00:00"))
    except ValueError:
        raise InvalidEvidence("冻结日期或时间无效") from None
    return label(part), (label(batch), instant, count)


def load(file, mode):
    header = HEADERS[mode]
    parse = permission if mode == "rbac" else manifest
    records = {}
    snapshot = None
    rows = csv.reader(file, strict=True)
    try:
        if tuple(next(rows, [])) != header:
            raise InvalidEvidence("表头应为 " + ",".join(header))
        for values in rows:
            if len(values) != len(header):
                raise InvalidEvidence("空行或列数不符")
            key, record = parse(*values)
            if key in records:
                raise InvalidEvidence("用例或分片标识重复")
            if mode == "migration":
                if snapshot is not None and snapshot != record[:2]:
                    raise InvalidEvidence("清单内混有不同批次或冻结时点")
                snapshot = record[:2]
            records[key] = rows.line_num, record
        if not records:
            raise InvalidEvidence("缺少数据行")
    except (csv.Error, UnicodeError):
        raise InvalidEvidence("CSV 格式或字符编码无效") from None
    except InvalidEvidence as error:
        raise InvalidEvidence(f"第 {rows.line_num} 行，{error}") from None
    return records


def compare(mode, expected, observed):
    fields = ("status", "visible", "effect") if mode == "rbac" else ("batch", "frozen_at", "count")
    for key, (line, record) in expected.items():
        if key not in observed:
            yield f"期望第 {line} 行缺少实测证据"
            continue
        actual_line, actual = observed[key]
        changed = [name for name, a, b in zip(fields, record, actual) if a != b]
        if changed:
            yield f"期望第 {line} 行与实测第 {actual_line} 行不符，差异列 " + ", ".join(changed)
    for key, (line, _) in observed.items():
        if key not in expected:
            yield f"实测第 {line} 行超出期望范围"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__,
                                     epilog="。".join(k + " 表头 " + ",".join(v) for k, v in HEADERS.items()))
    parser.add_argument("mode", choices=HEADERS)
    parser.add_argument("expected", type=Path, help="预先确认的权限期望或源端清单")
    parser.add_argument("observed", type=Path, help="独立采集的实际结果或导出清单")
    args = parser.parse_args(argv)
    try:
        if not args.expected.is_file() or not args.observed.is_file():
            raise InvalidEvidence("请提供两份可读的本地文件")
        if args.expected.samefile(args.observed):
            raise InvalidEvidence("不能用同一文件自证")
        data = []
        for name, path in (("期望", args.expected), ("实测", args.observed)):
            with path.open(encoding="utf-8-sig", newline="") as file:
                try:
                    data.append(load(file, args.mode))
                except InvalidEvidence as error:
                    raise InvalidEvidence(name + "文件" + str(error)) from None
    except OSError:
        print("文件读取失败，请检查路径和权限", file=sys.stderr)
        return 2
    except InvalidEvidence as error:
        print(error, file=sys.stderr)
        return 2
    differences = 0
    for issue in compare(args.mode, *data):
        differences += 1
        if differences <= 20:
            print(issue, file=sys.stderr)
    if differences:
        print(f"共 {differences} 项差异，最多显示 20 项", file=sys.stderr)
        return 1
    print(f"已核对 {len(data[0])} 项，所给证据一致")
    return 0


if __name__ == "__main__":
    sys.exit(main())
