"""Only use generated tiny PE images for incoming-call checks."""
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch as override

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from compatibility_fixture import make_fixture, patch
from tools.compatibility import actor_calls
from tools.compatibility.pe import Image


def call(site, target):
    return b'\xe8' + struct.pack('<i', target - site - 5)


class IncomingTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = Path(directory.name) / '合成 调用.exe'
        self.rvas = make_fixture(self.path, shift=0x100, image_base=0x180000000)
        self.actor = self.rvas['actor']
        self.start = self.rvas['update']

    def evidence(self, functions=None):
        image = Image(self.path)
        if functions is None:
            functions = image.functions()
        return actor_calls.incoming_calls(image, functions, [self.actor])[self.actor]

    def test_exact_targets_and_signed_displacements(self):
        # Three sites in one .pdata range. First and last point forward.
        other = self.rvas['yaw']
        start = self.start
        patch(self.path, start, call(start, self.actor) + call(start + 5, other)
              + b'\x90' + call(start + 11, self.actor))
        image = Image(self.path)
        untouched = self.rvas['cache']
        results = actor_calls.incoming_calls(image, image.functions(), {self.actor, other, untouched})
        self.assertEqual(results[self.actor]['callers'],
                         [{'start': start, 'site': start}, {'start': start, 'site': start + 11}])
        self.assertEqual(results[self.actor]['verified_count'], 2)
        self.assertEqual(results[other]['verified_count'], 1)
        self.assertEqual(results[other]['unverified_count'], 0)
        self.assertEqual(results[untouched]['raw_count'], 0)
        self.assertEqual(actor_calls.incoming_calls(image, image.functions(), []), {})
        self.assertEqual(image.data, self.path.read_bytes())

    def test_embedded_and_unreachable(self):
        for prefix in ('48b8', 'c3', 'f3c3', 'eb00', 'ffe0', '0f0b', 'cc', '60'):
            with self.subTest(prefix=prefix):
                data = bytes.fromhex(prefix)
                site = self.start + len(data)
                patch(self.path, self.start, (data + call(site, self.actor)).ljust(16, b'\x90'))
                item = self.evidence()
                self.assertEqual(item['raw_count'], 1)
                self.assertEqual(item['verified_count'], 0)
                self.assertEqual(item['unverified'], {'not_boundary_or_unreachable': 1})

    def test_pdata_gap_short_range_and_no_directory(self):
        for site in (0x3000, self.start + 13):
            patch(self.path, site, call(site, self.actor))
        patch(self.path, self.start, call(self.start, self.actor))
        item = self.evidence()
        self.assertEqual(item['unverified'], {'no_range': 2})
        self.assertEqual(item['verified_count'], 1)
        self.assertEqual(self.evidence([])['unverified'], {'no_range': 3})

    def test_nonexecutable_and_incomplete_sites_do_not_count(self):
        patch(self.path, 0x5000, call(0x5000, self.actor))
        # The displacement would match if the scanner crossed into .rdata.
        encoded = call(0x3FFF, self.actor)
        patch(self.path, 0x3FFF, encoded[:1])
        patch(self.path, 0x4000, encoded[1:])
        self.assertEqual(self.evidence()['raw_count'], 0)

    def test_sampling_and_budgets_keep_raw_counts(self):
        patch(self.path, self.start, b''.join(call(self.start + i, self.actor) for i in (0, 5, 10)))
        with override.object(actor_calls, '_SAMPLE', 1):
            item = self.evidence()
            self.assertEqual(item['verified_count'], 3)
            self.assertEqual(len(item['callers']), 1)
        with override.object(actor_calls, '_MAX_PREFIX', 10), override.object(actor_calls, '_DECODE_BUDGET', 5):
            item = self.evidence()
            self.assertEqual(item['unverified'], {'budget': 1, 'prefix_limit': 1})
            self.assertEqual(item['verified_count'], 1)
            self.assertEqual(item['unverified_count'], 2)
            self.assertEqual(item['raw_count'], 3)


if __name__ == '__main__':
    unittest.main()
