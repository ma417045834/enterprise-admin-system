"""python3 -B -m unittest discover -s evals -p test_evidence.py"""

from contextlib import redirect_stdout, redirect_stderr
from importlib.util import module_from_spec, spec_from_file_location
from io import StringIO
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest


spec = spec_from_file_location("check_evidence", Path(__file__).resolve().parents[1] / "scripts/check_evidence.py")
tool = module_from_spec(spec)
spec.loader.exec_module(tool)

RBAC = """case_id,status,visible,effect
self,200,row:A|field:name,none
empty,200,-,none
denied,403,-,none
approve,200,-,approved:1
"""
SOURCE = """batch,frozen_at,part,count
B1,2026-12-01T00:00:00Z,orders:01,0
B1,2026-12-01T00:00:00Z,orders:02,10
"""


class CheckEvidenceTest(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.first = Path(tmp.name, "expected.csv")
        self.second = Path(tmp.name, "observed.csv")

    def check(self, mode, first, second, code, same_file=False):
        self.first.write_text(first, encoding="utf-8")
        self.second.write_text(second, encoding="utf-8")
        files = [self.first, self.first if same_file else self.second]
        output = StringIO()
        with redirect_stdout(output), redirect_stderr(output):
            result = tool.main([mode, *map(str, files)])
        self.assertEqual(code, result, output.getvalue())
        for token in ("secret", "角色:甲", "字段:报价", "字段:其他"):
            self.assertNotIn(token, output.getvalue())
        self.assertEqual(first, self.first.read_text(encoding="utf-8"))
        self.assertEqual(second, self.second.read_text(encoding="utf-8"))

    def test_rbac_matches_by_id_and_set(self):
        header, *rows = RBAC.splitlines()
        observed = "\n".join([header] + rows[::-1]).replace("row:A|field:name", "field:name|row:A")
        self.check("rbac", RBAC, "\ufeff" + observed, 0)

    def test_rbac_detects_missing_extra_and_semantic_changes(self):
        for old, new in [("denied,403,-,none\n", ""), ("self", "secret"),
                         ("403", "200"), ("row:A", "row:A|field:secret"),
                         ("empty,200,-", "empty,200,row:B"), ("approved:1", "approved:2")]:
            with self.subTest(old=old):
                self.check("rbac", RBAC, RBAC.replace(old, new), 1)
        self.check("rbac", RBAC, RBAC + "extra,404,-,none\n", 1)

    def test_unicode_aliases_are_supported_and_not_echoed(self):
        expected = RBAC.replace("self", "角色:甲").replace("field:name", "字段:报价")
        self.check("rbac", expected, expected, 0)
        self.check("rbac", expected, expected.replace("字段:报价", "字段:其他"), 1)
        self.check("rbac", expected, expected.replace("角色:甲", "角色 甲"), 2)
        manifest = SOURCE.replace("orders", "订单")
        self.check("migration", manifest, manifest, 0)

    def test_rbac_invalid(self):
        for old, new in [("403", "600"), ("200", ""), ("self", " "), ("self", "empty"),
                         ("none", ""), ("row:A", "field:name"), ("row:A", "secret|"),
                         ("row:A", "-"), ("row:A", ""), ("case_id", "case")]:
            with self.subTest(old=old):
                self.check("rbac", RBAC, RBAC.replace(old, new), 2)

    def test_manifest_counts_empty_part_and_equivalent_offsets(self):
        self.check("migration", SOURCE, SOURCE.replace("00:00:00Z", "08:00:00+08:00"), 0)

    def test_manifest_mismatch(self):
        for old, new in [("B1", "secret"), (",10", ",11"), ("01T", "02T"),
                         ("B1,2026-12-01T00:00:00Z,orders:01,0\n", "")]:
            with self.subTest(old=old):
                self.check("migration", SOURCE, SOURCE.replace(old, new), 1)
        self.check("migration", SOURCE, SOURCE + "B1,2026-12-01T00:00:00Z,orders:03,0\n", 1)

    def test_manifest_invalid_or_mixed(self):
        for old, new in [("B1", "B2"), ("B1", ""), ("01T", "02T"), ("01T", "32T"),
                         ("Z", ""), ("Z", "+01:99"), ("orders:02", "orders:01"),
                         ("orders:01", ""), (",10", ",-1"), (",0", ",0.0"), (",10", ",")]:
            with self.subTest(old=old, new=new):
                bad = SOURCE.replace(old, new, 1)
                self.check("migration", SOURCE, bad, 2)
                self.check("migration", bad, SOURCE, 2)

    def test_both_modes_require_two_independent_nonempty_files(self):
        for mode, valid in [("rbac", RBAC), ("migration", SOURCE)]:
            self.check(mode, valid, valid, 2, same_file=True)
            for bad in ["", valid.splitlines()[0], valid + "\n", valid + '"secret', valid + "x,y\n"]:
                self.check(mode, valid, bad, 2)
                self.check(mode, bad, valid, 2)


if __name__ == "__main__":
    unittest.main()
