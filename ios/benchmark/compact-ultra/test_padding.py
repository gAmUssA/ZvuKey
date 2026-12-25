import array
import struct
import unittest

SAMPLE_RATE = 16_000
SAMPLES_3S = 3 * SAMPLE_RATE
SAMPLES_5S = 5 * SAMPLE_RATE
SAMPLES_FULL = 15 * SAMPLE_RATE
INT32_MAX = (1 << 31) - 1
FLOAT32_STRIDE = 4


class MockMLMultiArray:
    def __init__(self, shape, data_type="float32", strides=None, backing_elements=None):
        self.shape = tuple(shape)
        self.data_type = data_type
        count = 1
        for dim in self.shape:
            count *= dim
        self.count = count
        if strides is None:
            if len(self.shape) == 2:
                self.strides = (self.shape[1], 1)
            elif len(self.shape) == 1:
                self.strides = (1,)
            else:
                self.strides = ()
        else:
            self.strides = tuple(strides)
        itemsize = {"float32": 4, "int32": 4, "float16": 2}[data_type]
        alloc_count = (
            count if backing_elements is None else max(count, backing_elements)
        )
        self.buffer = bytearray(alloc_count * itemsize)

    def as_float32_bytes(self, n):
        return bytes(self.buffer[: n * FLOAT32_STRIDE])

    def set_scalar_int32(self, value):
        struct.pack_into("<i", self.buffer, 0, value)

    def get_scalar_int32(self):
        return struct.unpack_from("<i", self.buffer, 0)[0]


class MockMLArrayCache:
    def __init__(self):
        self._store = {}

    def get_array(self, shape, data_type="float32"):
        key = (tuple(shape), data_type)
        if key not in self._store:
            self._store[key] = MockMLMultiArray(shape=shape, data_type=data_type)
        return self._store[key]

    def inject(self, shape, data_type, multi_array):
        self._store[(tuple(shape), data_type)] = multi_array


def to_f32_array(values):
    buf = array.array("f", values)
    assert buf.itemsize == FLOAT32_STRIDE
    return buf


def make_signal(n, offset=0.0):
    if n == 0:
        return to_f32_array([])
    return to_f32_array(((i % 251) - 125.0) * 0.004 + offset for i in range(n))


def prepare_preprocessor_input_reference(
    audio_samples, actual_length=None, padded_count=None
):
    if padded_count is not None and padded_count < 0:
        raise ValueError(f"paddedCount must be non-negative (got {padded_count})")

    target_length = len(audio_samples) if padded_count is None else padded_count
    if target_length > INT32_MAX:
        raise ValueError(f"targetLength exceeds Int32.max (got {target_length})")

    if len(audio_samples) < target_length:
        padded = to_f32_array(audio_samples)
        padded.extend(array.array("f", [0.0]) * (target_length - len(audio_samples)))
    elif len(audio_samples) > target_length:
        padded = to_f32_array(audio_samples[:target_length])
    else:
        padded = to_f32_array(audio_samples)

    actual_audio_length = (
        target_length
        if actual_length is None
        else min(max(0, actual_length), target_length)
    )

    audio_array = MockMLMultiArray(shape=(1, target_length), data_type="float32")
    if target_length > 0:
        raw = padded.tobytes()
        audio_array.buffer[: len(raw)] = raw

    length_array = MockMLMultiArray(shape=(1,), data_type="int32")
    length_array.set_scalar_int32(actual_audio_length)
    return {"audio_signal": audio_array, "audio_length": length_array}


def prepare_preprocessor_input_direct(
    cache, audio_samples, actual_length=None, padded_count=None, metrics=None
):
    if padded_count is not None and padded_count < 0:
        raise ValueError(f"paddedCount must be non-negative (got {padded_count})")

    target_length = len(audio_samples) if padded_count is None else padded_count
    if target_length > INT32_MAX:
        raise ValueError(f"targetLength exceeds Int32.max (got {target_length})")

    if actual_length is not None:
        actual_audio_length = min(max(0, actual_length), target_length)
    else:
        actual_audio_length = target_length

    audio_array = cache.get_array(shape=(1, target_length), data_type="float32")

    if not (
        audio_array.data_type == "float32"
        and len(audio_array.shape) == 2
        and audio_array.shape[0] == 1
        and audio_array.shape[1] == target_length
        and audio_array.count >= target_length
        and len(audio_array.strides) == 2
        and (target_length <= 1 or audio_array.strides[1] == 1)
    ):
        raise ValueError(
            f"Cached audio_signal MLMultiArray must be contiguous .float32 with shape [1, {target_length}]"
        )

    copied = 0
    zeroed = 0
    if target_length > 0:
        copy_count = min(len(audio_samples), target_length)
        if copy_count > 0:
            src_bytes = memoryview(audio_samples).cast("B")[
                : copy_count * FLOAT32_STRIDE
            ]
            audio_array.buffer[: copy_count * FLOAT32_STRIDE] = src_bytes
            copied = copy_count

        tail_count = target_length - copy_count
        if tail_count > 0:
            start = copy_count * FLOAT32_STRIDE
            end = target_length * FLOAT32_STRIDE
            audio_array.buffer[start:end] = bytes(tail_count * FLOAT32_STRIDE)
            zeroed = tail_count

    if metrics is not None:
        metrics["copied_floats"] = copied
        metrics["zeroed_floats"] = zeroed

    length_array = MockMLMultiArray(shape=(1,), data_type="int32")
    length_array.set_scalar_int32(actual_audio_length)
    return {"audio_signal": audio_array, "audio_length": length_array}


class TestPreparePreprocessorInputParity(unittest.TestCase):
    def assert_parity(self, cache, samples, actual_length=None, padded_count=None):
        expected = prepare_preprocessor_input_reference(
            samples, actual_length=actual_length, padded_count=padded_count
        )
        metrics = {}
        actual = prepare_preprocessor_input_direct(
            cache,
            samples,
            actual_length=actual_length,
            padded_count=padded_count,
            metrics=metrics,
        )
        target_length = len(samples) if padded_count is None else padded_count
        self.assertEqual(actual["audio_signal"].shape, (1, target_length))
        self.assertEqual(actual["audio_signal"].data_type, "float32")
        self.assertEqual(
            actual["audio_signal"].as_float32_bytes(target_length),
            expected["audio_signal"].as_float32_bytes(target_length),
        )
        self.assertEqual(
            actual["audio_length"].get_scalar_int32(),
            expected["audio_length"].get_scalar_int32(),
        )
        return actual, metrics

    def test_default_signature_unchanged(self):
        cache = MockMLArrayCache()
        samples = make_signal(12_345)
        out_nil, metrics_nil = self.assert_parity(cache, samples)
        self.assertEqual(out_nil["audio_length"].get_scalar_int32(), 12_345)
        self.assertEqual(metrics_nil["copied_floats"], 12_345)
        self.assertEqual(metrics_nil["zeroed_floats"], 0)

        out_explicit, _ = self.assert_parity(cache, samples, actual_length=9_876)
        self.assertEqual(out_explicit["audio_length"].get_scalar_int32(), 9_876)

    def test_padding_3s_bucket(self):
        cache = MockMLArrayCache()
        samples = make_signal(28_000)
        out, metrics = self.assert_parity(
            cache, samples, actual_length=28_000, padded_count=SAMPLES_3S
        )
        self.assertEqual(out["audio_length"].get_scalar_int32(), 28_000)
        self.assertEqual(metrics["copied_floats"], 28_000)
        self.assertEqual(metrics["zeroed_floats"], SAMPLES_3S - 28_000)

        out_nil, _ = self.assert_parity(
            cache, samples, actual_length=None, padded_count=SAMPLES_3S
        )
        self.assertEqual(out_nil["audio_length"].get_scalar_int32(), SAMPLES_3S)

    def test_padding_5s_bucket(self):
        cache = MockMLArrayCache()
        samples = make_signal(56_320)
        out, metrics = self.assert_parity(
            cache, samples, actual_length=56_320, padded_count=SAMPLES_5S
        )
        self.assertEqual(out["audio_length"].get_scalar_int32(), 56_320)
        self.assertEqual(metrics["copied_floats"], 56_320)
        self.assertEqual(metrics["zeroed_floats"], SAMPLES_5S - 56_320)

        out_nil, _ = self.assert_parity(
            cache, samples, actual_length=None, padded_count=SAMPLES_5S
        )
        self.assertEqual(out_nil["audio_length"].get_scalar_int32(), SAMPLES_5S)

    def test_full_15s_exact_and_full_retry_semantics(self):
        cache = MockMLArrayCache()
        full_samples = make_signal(SAMPLES_FULL)
        out_full, metrics_full = self.assert_parity(
            cache, full_samples, actual_length=SAMPLES_FULL, padded_count=SAMPLES_FULL
        )
        self.assertEqual(out_full["audio_length"].get_scalar_int32(), SAMPLES_FULL)
        self.assertEqual(metrics_full["copied_floats"], SAMPLES_FULL)
        self.assertEqual(metrics_full["zeroed_floats"], 0)

        short_samples = make_signal(SAMPLES_3S, offset=0.25)
        out_retry, metrics_retry = self.assert_parity(
            cache, short_samples, actual_length=None, padded_count=SAMPLES_FULL
        )
        self.assertIs(out_retry["audio_signal"], out_full["audio_signal"])
        self.assertEqual(out_retry["audio_length"].get_scalar_int32(), SAMPLES_FULL)
        self.assertEqual(metrics_retry["copied_floats"], SAMPLES_3S)
        self.assertEqual(metrics_retry["zeroed_floats"], SAMPLES_FULL - SAMPLES_3S)

        out_eff, _ = self.assert_parity(
            cache, short_samples, actual_length=SAMPLES_3S, padded_count=SAMPLES_FULL
        )
        self.assertEqual(out_eff["audio_length"].get_scalar_int32(), SAMPLES_3S)

    def test_dirty_cache_reuse_wipes_nonzero_negzero_inf_nan(self):
        cache = MockMLArrayCache()
        for bucket in (SAMPLES_3S, SAMPLES_5S, SAMPLES_FULL):
            cached = cache.get_array(shape=(1, bucket), data_type="float32")
            dirty_pattern = struct.pack(
                "<4I", 0x3F800000, 0x80000000, 0x7F800000, 0x7FC00001
            )
            repeats = (bucket + 3) // 4
            cached.buffer[: bucket * FLOAT32_STRIDE] = (dirty_pattern * repeats)[
                : bucket * FLOAT32_STRIDE
            ]

            short = make_signal(1_234, offset=-0.1)
            out, metrics = self.assert_parity(
                cache, short, actual_length=1_234, padded_count=bucket
            )
            self.assertIs(out["audio_signal"], cached)
            self.assertEqual(metrics["copied_floats"], 1_234)
            self.assertEqual(metrics["zeroed_floats"], bucket - 1_234)
            tail = cached.buffer[1_234 * FLOAT32_STRIDE : bucket * FLOAT32_STRIDE]
            self.assertEqual(tail, bytes((bucket - 1_234) * FLOAT32_STRIDE))

    def test_dirty_cache_sequential_reuse_across_lengths(self):
        cache = MockMLArrayCache()
        cached = cache.get_array(shape=(1, SAMPLES_FULL), data_type="float32")
        for length, actual in (
            (SAMPLES_FULL, SAMPLES_FULL),
            (SAMPLES_3S, SAMPLES_3S),
            (SAMPLES_5S, None),
            (1, 1),
            (0, 0),
            (SAMPLES_FULL, None),
        ):
            samples = make_signal(length, offset=0.05 * (length % 7))
            out, _ = self.assert_parity(
                cache, samples, actual_length=actual, padded_count=SAMPLES_FULL
            )
            self.assertIs(out["audio_signal"], cached)

    def test_empty_inputs(self):
        cache = MockMLArrayCache()
        empty = to_f32_array([])

        dirty = cache.get_array(shape=(1, SAMPLES_3S), data_type="float32")
        dirty.buffer[:] = b"\xff" * len(dirty.buffer)

        out_zero, metrics_zero = self.assert_parity(
            cache, empty, actual_length=0, padded_count=SAMPLES_3S
        )
        self.assertIs(out_zero["audio_signal"], dirty)
        self.assertEqual(out_zero["audio_length"].get_scalar_int32(), 0)
        self.assertEqual(metrics_zero["copied_floats"], 0)
        self.assertEqual(metrics_zero["zeroed_floats"], SAMPLES_3S)
        self.assertEqual(
            dirty.as_float32_bytes(SAMPLES_3S), bytes(SAMPLES_3S * FLOAT32_STRIDE)
        )

        out_nil, _ = self.assert_parity(
            cache, empty, actual_length=None, padded_count=SAMPLES_3S
        )
        self.assertEqual(out_nil["audio_length"].get_scalar_int32(), SAMPLES_3S)

        out_unpadded, metrics_unpadded = self.assert_parity(
            cache, empty, actual_length=None, padded_count=None
        )
        self.assertEqual(out_unpadded["audio_signal"].shape, (1, 0))
        self.assertEqual(out_unpadded["audio_length"].get_scalar_int32(), 0)
        self.assertEqual(metrics_unpadded["copied_floats"], 0)
        self.assertEqual(metrics_unpadded["zeroed_floats"], 0)

        out_pad0, _ = self.assert_parity(cache, empty, actual_length=0, padded_count=0)
        self.assertEqual(out_pad0["audio_signal"].shape, (1, 0))
        self.assertEqual(out_pad0["audio_length"].get_scalar_int32(), 0)

    def test_trimmed_inputs(self):
        cache = MockMLArrayCache()
        long_5s = make_signal(SAMPLES_5S + 12_000)

        out_nil, metrics_nil = self.assert_parity(
            cache, long_5s, actual_length=None, padded_count=SAMPLES_5S
        )
        self.assertEqual(out_nil["audio_length"].get_scalar_int32(), SAMPLES_5S)
        self.assertEqual(metrics_nil["copied_floats"], SAMPLES_5S)
        self.assertEqual(metrics_nil["zeroed_floats"], 0)

        out_clamped, _ = self.assert_parity(
            cache, long_5s, actual_length=len(long_5s), padded_count=SAMPLES_5S
        )
        self.assertEqual(out_clamped["audio_length"].get_scalar_int32(), SAMPLES_5S)

        out_smaller, _ = self.assert_parity(
            cache, long_5s, actual_length=SAMPLES_3S, padded_count=SAMPLES_5S
        )
        self.assertEqual(out_smaller["audio_length"].get_scalar_int32(), SAMPLES_3S)

        long_full = make_signal(SAMPLES_FULL + 4_096)
        out_full_trim, _ = self.assert_parity(
            cache, long_full, actual_length=None, padded_count=SAMPLES_FULL
        )
        self.assertEqual(out_full_trim["audio_length"].get_scalar_int32(), SAMPLES_FULL)

        out_trim0, metrics_trim0 = self.assert_parity(
            cache, long_5s, actual_length=100, padded_count=0
        )
        self.assertEqual(out_trim0["audio_signal"].shape, (1, 0))
        self.assertEqual(out_trim0["audio_length"].get_scalar_int32(), 0)
        self.assertEqual(metrics_trim0["copied_floats"], 0)
        self.assertEqual(metrics_trim0["zeroed_floats"], 0)

    def test_ane_row_aligned_stride0_and_guards(self):
        cache = MockMLArrayCache()
        aligned = MockMLMultiArray(
            shape=(1, SAMPLES_3S),
            data_type="float32",
            strides=(SAMPLES_3S + 16, 1),
            backing_elements=SAMPLES_3S + 16,
        )
        cache.inject((1, SAMPLES_3S), "float32", aligned)
        samples = make_signal(10_000)
        out, _ = self.assert_parity(
            cache, samples, actual_length=10_000, padded_count=SAMPLES_3S
        )
        self.assertIs(out["audio_signal"], aligned)

        out_neg_actual, _ = self.assert_parity(
            cache, samples, actual_length=-42, padded_count=SAMPLES_3S
        )
        self.assertEqual(out_neg_actual["audio_length"].get_scalar_int32(), 0)

        with self.assertRaises(ValueError):
            prepare_preprocessor_input_direct(cache, samples, padded_count=-1)

        with self.assertRaises(ValueError):
            prepare_preprocessor_input_direct(
                cache, samples, padded_count=INT32_MAX + 1
            )

        non_contig = MockMLMultiArray(
            shape=(1, 16), data_type="float32", strides=(32, 2), backing_elements=32
        )
        cache.inject((1, 16), "float32", non_contig)
        with self.assertRaises(ValueError):
            prepare_preprocessor_input_direct(cache, make_signal(8), padded_count=16)

        wrong_dtype = MockMLMultiArray(shape=(1, 16), data_type="float16")
        cache.inject((1, 16), "float32", wrong_dtype)
        with self.assertRaises(ValueError):
            prepare_preprocessor_input_direct(cache, make_signal(8), padded_count=16)

        wrong_shape = MockMLMultiArray(shape=(2, 8), data_type="float32")
        cache.inject((1, 16), "float32", wrong_shape)
        with self.assertRaises(ValueError):
            prepare_preprocessor_input_direct(cache, make_signal(8), padded_count=16)

        single = MockMLMultiArray(shape=(1, 1), data_type="float32", strides=(64, 4))
        cache.inject((1, 1), "float32", single)
        out_single, _ = self.assert_parity(cache, make_signal(1), padded_count=1)
        self.assertEqual(out_single["audio_length"].get_scalar_int32(), 1)


if __name__ == "__main__":
    unittest.main(verbosity=2)
