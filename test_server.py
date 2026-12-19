import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import MagicMock, patch

sys.modules['pythoncom'] = MagicMock()
sys.modules['win32com'] = MagicMock()
sys.modules['win32com.client'] = sys.modules['win32com'].client
import server as s


class Tests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        s.ROOT = Path(folder.name)
        self.app = MagicMock()
        self.doc = self.app.ActiveDocument
        self.doc.Path = folder.name
        self.doc.Name = 'sample.dwg'
        self.doc.FullName = str(s.ROOT / self.doc.Name)
        self.doc.Saved = True
        Path(self.doc.FullName).write_text('original')
        p = patch.object(s, 'application', return_value=self.app)
        p.start()
        self.addCleanup(p.stop)

    def test_edit(self):
        self.doc.ModelSpace.AddLine.return_value.Handle = 'D'
        result = s.draw('line', [[1,2],[3,4]])
        self.assertEqual(result['data']['result'], 'D')
        self.assertEqual((s.ROOT/result['data']['backup']).read_text(),'original')
        self.doc.StartUndoMark.assert_called_once()
        self.doc.EndUndoMark.assert_called_once()
        self.assertTrue(json.loads((s.ROOT/'cadlink.jsonl').read_text().splitlines()[-1])['ok'])

    def test_failure(self):
        self.doc.ModelSpace.AddLine.side_effect = RuntimeError('private')
        result = s.draw('line',[[1,2],[3,4]])
        self.assertFalse(result['ok'])
        self.assertNotIn('private',str(result))
        self.doc.EndUndoMark.assert_called_once()

    def test_preview(self):
        self.assertTrue(s.layer('delete','test')['data']['requires_confirmation'])
        self.doc.StartUndoMark.assert_not_called()

    def test_paths(self):
        for f in ['../bad.dwg','a/b.dwg','C:bad.dwg','test.exe','a\\test.dwg']:
            with self.assertRaises(ValueError):
                s.safe(f,['.dwg'])
        self.doc.FullName='unsafe.dwg'
        self.assertFalse(s.layer('create','test')['ok'])
        self.doc.StartUndoMark.assert_not_called()

    def test_report(self):
        self.assertEqual(s.calibrate([0,0],[3,4],10)['data']['factor'],2)
        self.assertFalse(s.compare([100,103],[100,100])['data']['pass'])
        self.assertTrue(s.compare([101],[100])['data']['pass'])

if __name__ == '__main__':
    if '--stdio' in sys.argv:
        s.mcp.run(transport='stdio')
    else:
        unittest.main()
