"""Check alignment, overlap and coverage through the keyboard's 90-second cutoff."""

import unittest


class WindowTests(unittest.TestCase):
    def test_whole_recording_fits_the_encoder_in_overlapping_chunks(self):
        rate = 16_000
        hop = 160
        frame = 1_280
        limit = 90 * rate
        for seconds in (5, 10, 15):
            capacity = seconds * rate
            for context in (0, frame):
                chunk = (capacity - context - hop) // frame * frame
                stride = chunk - 2 * rate
                self.assertGreater(stride, 0)
                self.assertLessEqual((chunk + context + hop - 1) // hop, seconds * 100)
                boundaries = (capacity - 1, capacity, capacity + 1, limit, 410_624)
                for count in (*range(1, limit, hop), *boundaries):
                    end = 0
                    for start in range(0, count, stride):
                        self.assertLessEqual(start, end)
                        end = min(count, start + chunk)
                        self.assertLessEqual(
                            end - start + (context if start else 0), capacity
                        )
                        if end == count:
                            break
                    self.assertEqual(end, count)


if __name__ == "__main__":
    unittest.main()
