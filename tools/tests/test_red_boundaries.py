"""Check isolation between the real index, test fixtures and the local record store."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import red_gate


class Boundaries(unittest.TestCase):
    def test_tree_is_private_to_gate(self):
        with tempfile.TemporaryDirectory() as temp:
            items = Path(temp) / "items.json"
            items.write_text(json.dumps([dict(name="probe", where="local", required=False, changes="both",
                                             command=["{python}", "-c", "import os; assert 'FREDS_PROPOSED_TREE' not in os.environ"])]))
            env = dict(os.environ, FREDS_CHECK_ROOT=temp, FREDS_CHECK_ITEMS=str(items), FREDS_PROPOSED_TREE="a"*40)
            proc = subprocess.run([sys.executable, str(TOOLS / "check.py"), "--only", "probe"],
                                  env=env, capture_output=True)
            self.assertEqual(proc.returncode, 0, proc.stdout)

    def test_gdscript_annotations_and_multiline_header(self):
        before = b"@warning_ignore(\"unused_parameter\")\nfunc test_case(\n\tvalue = 1\n) -> void:\n\tpass\n"
        after = before.replace(b"unused_parameter", b"unused_variable")
        self.assertNotEqual(red_gate.functions("suite.gd", before), red_gate.functions("suite.gd", after))

    def test_python_free_test_is_an_obligation(self):
        self.assertIn("test_free", red_gate.functions("suite.py", b"def test_free():\n    assert True\n"))

    def test_gdunit_duplicate_cases_cannot_mask_a_skip(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "cases.xml"
            path.write_text('<testsuites><testsuite name="demo" package="tests">'
                            '<testcase name="test_one"><skipped/></testcase>'
                            '<testcase name="test_one"><failure/></testcase></testsuite></testsuites>')
            with self.assertRaises(ValueError):
                red_gate.gd_results(path, "tests/demo.gd")
