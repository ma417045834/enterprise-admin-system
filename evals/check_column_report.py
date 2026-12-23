"""核对一次性 psql 测试的输出。只读标准输入，不连接数据库或回显数据。"""

from collections import Counter
import csv
import sys


def main():
    # 每列一个合法但不匹配的值，另有四组非法值，测试集在 test_entity_columns.sql。
    checks = {"code": "max_length", "units": "numeric_precision", "rounded": "numeric_scale"}
    expected = Counter({(col, "{" + kind + "}"): 1 for col, kind in checks.items()})
    expected.update({(col, "{invalid_contract}"): 4 for col in checks})
    actual = Counter()
    complete = False
    try:
        for row in csv.reader(sys.stdin, strict=True):
            if row[:2] == ["skill_eval", "bounds"] and len(row) == 6:
                actual[row[2], row[3]] += 1
            complete = row == ["skill_eval_complete"]
    except (csv.Error, UnicodeError):
        complete = False
    if not complete or actual != expected:
        print("列映射回归未执行完毕，或错误分类与预期不符", file=sys.stderr)
        return 1
    print(f"通过 {sum(actual.values())} 项列映射错误分类核对")
    return 0


if __name__ == "__main__":
    sys.exit(main())
