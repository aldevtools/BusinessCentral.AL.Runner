"""corpus-writer: a cut observation is refused, never written. Run: python3 tools/tests/test_corpus_writer.py"""
import os, subprocess, sys, tempfile, unittest
from xml.sax.saxutils import escape, quoteattr

TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'corpus-writer')
RS, US = '\u241e', '\u241f'
PAIR = 'a' + US + '1' + RS
AL = 'codeunit 50000 "T"\n{\n    [Test]\n    procedure P()\n%s    begin\n        Observer.Finish();\n    end;\n}\n'


def run(script, *args):
    return subprocess.run([sys.executable, os.path.join(TOOLS, script)] + list(args), capture_output=True, text=True)


class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def write(self, name, text):
        path = os.path.join(self.tmp.name, name)
        with open(path, 'w', encoding='utf-8') as f:
            f.write(text)
        return path

    def read(self, path):
        with open(path, encoding='utf-8') as f:
            return f.read()


class Convert(Base):
    def convert(self, messages):
        cases = ''.join('<testcase classname="Codeunit 50000" name=%s><failure>%s</failure></testcase>'
                        % (quoteattr(n), escape(m)) for n, m in messages.items())
        obs = self.write('obs.xml', '<testsuite>%s</testsuite>' % cases)
        al = self.write('t.al', AL % '')
        return run('convert.py', obs, '-', al), self.read(al)

    def assert_refused(self, messages):
        r, al = self.convert(messages)
        self.assertNotEqual(r.returncode, 0, r.stdout)
        self.assertEqual(al, AL % '')

    def test_missing_continuation_after_a_whole_pair(self):
        self.assert_refused({'P': 'OBSERVE:' + PAIR + '<MORE>'})

    def test_continuation_with_another_message(self):
        self.assert_refused({'P': 'OBSERVE:' + PAIR + '<MORE>', 'P_More1': 'Some error'})

    def test_empty_continuation(self):
        self.assert_refused({'P': 'OBSERVE:' + PAIR + '<MORE>', 'P_More1': 'OBSERVEMORE:'})

    def test_message_cut_inside_a_pair(self):
        self.assert_refused({'P': 'OBSERVE:' + PAIR + 'b' + US})

    def test_complete_continuation_is_converted(self):
        r, al = self.convert({'P': 'OBSERVE:' + PAIR + '<MORE>', 'P_More1': 'OBSERVEMORE:' + PAIR})
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(al.count("Observer.Expect('a', '1');"), 2)


class AddMore(Base):
    def test_local_observer_is_refused(self):
        text = AL % '    var\n        Observer: Codeunit "Probe Observer";\n'
        al = self.write('t.al', text)
        r = run('addmore.py', al, 'P', '1')
        self.assertNotEqual(r.returncode, 0)
        self.assertEqual(self.read(al), text)

    def test_global_observer_gets_a_continuation_test(self):
        al = self.write('t.al', AL % '')
        r = run('addmore.py', al, 'P', '1')
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn('procedure P_More1()', self.read(al))


if __name__ == '__main__':
    unittest.main()
