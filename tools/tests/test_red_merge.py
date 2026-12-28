"""Regression coverage for checkout normalization, test boundaries and Git merges."""
import contextlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import red_gate


class MergeTests(unittest.TestCase):
    def setUp(self):
        stack = contextlib.ExitStack()
        self.addCleanup(stack.close)
        root = Path(stack.enter_context(tempfile.TemporaryDirectory())).resolve()
        stack.enter_context(contextlib.chdir(root))
        self.git("init", "-q", "-b", "develop")
        self.git("config", "core.hooksPath", ".disabled")
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "1+test@users.noreply.github.com")
        self.git("config", "commit.gpgsign", "false")
        Path("tools/tests").mkdir(parents=True)
        shutil.copyfile(TOOLS / "red_gate.py", "tools/red_gate.py")
        Path(".gitattributes").write_bytes(b"* text=auto eol=lf\n")
        self.note = Path("note.md")
        self.note.write_bytes(b"base\n")
        self.suite = Path("tools/tests/test_sample.py")
        self.data = b"import unittest\nclass Demo(unittest.TestCase):\n    def test_added(self): self.fail('red')\n"
        self.git("add", ".")
        self.git("commit", "-qm", "base")
        self.git("switch", "-qc", "setup-one")

    def git(self, *args):
        return subprocess.check_output(["git", *args], stderr=subprocess.PIPE, text=True).strip()

    def gate(self, *args):
        return subprocess.run([sys.executable, "tools/red_gate.py", *args], capture_output=True, text=True)

    def test_crlf_git_blob_matches(self):
        self.suite.write_bytes(self.data.replace(b"\n", b"\r\n"))
        run = self.gate("record", str(self.suite), "--reason", "missing behavior")
        self.assertEqual(run.returncode, 0, run.stderr)
        self.git("add", str(self.suite))
        check = self.gate("check", "--tree", self.git("write-tree"))
        self.assertEqual(check.returncode, 0, check.stderr)

    def test_multiline_body(self):
        for part in ('# outside', '    var value = """\nfunc fake():\n"""'):
            before = f"func test_body():\n    pass\n{part}\n    assert(true)\n\nfunc helper():\n    pass\n"
            after = before.replace("true", "false")
            self.assertNotEqual(red_gate.functions("demo.gd", before.encode())["test_body"],
                                red_gate.functions("demo.gd", after.encode())["test_body"])

    def test_merge_excludes_develop_only(self):
        self.note.write_bytes(b"work\n")
        self.git("commit", "-qam", "work")
        self.git("switch", "-q", "develop")
        self.note.write_bytes(b"upstream\n")
        self.suite.write_bytes(self.data)
        self.git("add", ".")
        self.git("commit", "-qm", "upstream")
        self.git("switch", "-q", "setup-one")
        with self.assertRaises(subprocess.CalledProcessError):
            self.git("merge", "--no-edit", "develop")
        self.note.write_bytes(b"resolved\n")
        self.git("add", ".")
        check = self.gate("check", "--tree", self.git("write-tree"))
        self.assertEqual(check.returncode, 0, check.stderr)
        self.suite.write_bytes(self.data.replace(b"test_added", b"test_new"))
        self.git("add", ".")
        check = self.gate("check", "--tree", self.git("write-tree"))
        self.assertIn("test_new", check.stderr)
