"""对真实 CLI 的正反测试。只在临时目录中写入合成评分。"""

import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


HERE = Path(__file__).resolve().parent


class RunnerTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        shutil.copyfile(HERE / "check.py", self.root / "check.py")
        self.put("cases.json", [{"id": "one", "prompt": "第一题"}, {"id": "two", "prompt": "第二题"}])
        rule = {"must": ["核对"], "forbid": ["盲目覆盖"]}
        self.put("rubrics.json", {"one": rule, "two": rule})

    def put(self, name, data):
        (self.root / name).write_text(json.dumps(data), encoding="utf-8")

    def cli(self, *args, status=0):
        result = subprocess.run([sys.executable, "-B", "check.py", *args], cwd=self.root,
                                capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, status, result.stderr)
        return result.stdout.strip()

    def test_blind_prompt_does_not_require_rubrics(self):
        self.cli()
        self.put("rubrics.json", {})
        self.cli(status=2)
        self.assertEqual(self.cli("--case", "two"), "第二题")
        self.cli("--case", "missing", status=2)

    def test_partial_and_failure(self):
        yes = {"must": [True], "forbid": [False], "evidence": "独立核对"}
        self.put("score.json", {"one": yes})
        self.assertIn("未测 1/2", self.cli("--score", "score.json"))
        self.put("score.json", {"one": yes, "two": dict(yes, must=[False], forbid=[True])})
        output = self.cli("--score", "score.json", status=1)
        self.assertIn("1/2", output)
        self.assertIn("must#1", output)
        self.assertIn("forbid#1", output)

    def test_invalid_score_not_counted(self):
        ok = {"must": [True], "forbid": [False], "evidence": "记录"}
        for data in ({}, {"unknown": ok}, {"one": dict(ok, evidence=" ")},
                     {"one": dict(ok, must=[1])}, {"one": dict(ok, forbid=[])}):
            self.put("score.json", data)
            self.cli("--score", "score.json", status=2)
        (self.root / "score.json").write_text('{"one":{},"one":{}}', encoding="utf-8")
        self.cli("--score", "score.json", status=2)
