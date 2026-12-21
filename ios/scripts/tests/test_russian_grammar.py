"""Offline checks for the build-only runtime and optional pack recipes."""

import base64
import hashlib
import importlib
import io
import json
import plistlib
import struct
from pathlib import Path
from types import ModuleType
from zipfile import ZipFile

import pytest

SCRIPTS = Path(__file__).resolve().parents[1]


@pytest.fixture
def runtime(monkeypatch, tmp_path) -> ModuleType:
    monkeypatch.syspath_prepend(SCRIPTS)
    module = importlib.import_module("grammar-runtime")
    monkeypatch.setattr(module, "CACHE", tmp_path)
    return module


@pytest.fixture
def recipe(monkeypatch) -> ModuleType:
    monkeypatch.syspath_prepend(SCRIPTS)
    return importlib.import_module("build-russian-grammar")


def test_runtime_integrity(runtime, tmp_path, monkeypatch):
    package = tmp_path / runtime.PACKAGE
    contents = b"synthetic package"
    package.write_bytes(contents)
    monkeypatch.setattr(runtime, "SHA512", base64.b64encode(hashlib.sha512(contents).digest()).decode())
    runtime.check_package(package)
    package.write_bytes(contents[:-1] + b"x")
    with pytest.raises(ValueError, match="package checksum"):
        runtime.prepare()


def test_cached_framework(runtime, tmp_path, monkeypatch):
    binary = tmp_path / "Runtime"
    binary.write_bytes(b"example")
    tree = hashlib.sha256(b"Runtime\0" + hashlib.sha256(binary.read_bytes()).digest())
    monkeypatch.setattr(runtime, "TREE", tree.hexdigest())
    runtime.check_framework(tmp_path)
    binary.write_bytes(b"modified")
    with pytest.raises(ValueError, match="framework checksum"):
        runtime.check_framework(tmp_path)
    (tmp_path / "Alias").symlink_to(binary)
    with pytest.raises(ValueError, match="symlink"):
        runtime.check_framework(tmp_path)


def test_only_iphone_slices(runtime, tmp_path):
    archive = io.BytesIO()
    names = ("ios-arm64", "ios-arm64_x86_64-simulator", "ios-arm64_x86_64-maccatalyst")
    libraries = [{"LibraryIdentifier": name} for name in names]
    with ZipFile(archive, "w") as source:
        source.writestr(f"{runtime.FRAMEWORK}/Info.plist", plistlib.dumps({"AvailableLibraries": libraries}))
        for name in names:
            source.writestr(f"{runtime.FRAMEWORK}/{name}/binary", name)
    with ZipFile(archive) as source:
        runtime.extract_ios(source, tmp_path)
    root = tmp_path / runtime.FRAMEWORK
    assert plistlib.loads((root / "Info.plist").read_bytes())["AvailableLibraries"] == libraries[:2]
    assert {entry.name for entry in root.iterdir()} == {"Info.plist", *names[:2]}


@pytest.mark.parametrize("valid", [True, False])
def test_source_pins(recipe, tmp_path, monkeypatch, valid):
    data = b"pinned"
    monkeypatch.setattr(recipe, "PINS", ((hashlib.sha256(data).hexdigest(), "config.json"),))

    def fetch(command, *, check):
        assert check
        assert recipe.REVISION in command[-1]
        Path(command[-2]).write_bytes(data if valid else b"wrong")

    monkeypatch.setattr(recipe.subprocess, "run", fetch)
    cached = tmp_path / "config.json"
    if not valid:
        with pytest.raises(ValueError, match="download checksum"):
            recipe.acquire(tmp_path)
        assert not cached.exists()
        return
    recipe.acquire(tmp_path)
    assert cached.read_bytes() == data
    recipe.acquire(tmp_path)
    cached.write_bytes(b"modified")
    with pytest.raises(ValueError, match="cached checksum"):
        recipe.acquire(tmp_path)


def test_release_contains_only_declared_files_and_notices(recipe, tmp_path):
    for name in recipe.FILES:
        (tmp_path / name).write_bytes(name.encode())
    (tmp_path / "unrelated").write_bytes(b"excluded")
    destination = tmp_path / "release"
    recipe.package(tmp_path, destination)
    with ZipFile(destination / recipe.ARCHIVE) as pack:
        assert pack.namelist() == list(recipe.FILES)
        assert pack.read("NOTICE.txt") == (destination / "NOTICE.txt").read_bytes()
        assert all(info.file_size == len(info.filename) for info in pack.infolist())
    checksums = (destination / "SHA256SUMS").read_text().splitlines()
    assert checksums == [
        f"{recipe.sha256(destination / name)}  {name}" for name in (recipe.ARCHIVE, "NOTICE.txt")
    ]


def test_offset_table(recipe, tmp_path):
    lexicon = importlib.import_module("russian_lexicon")
    path = tmp_path / "index"
    lexicon.table(path, {"б": 22, "а": 4})
    assert path.read_bytes() == struct.pack("<4I", 2, 0, 4, 9) + "а\0004б\00022".encode()
    for key in ("", "ab\0c"):
        with pytest.raises(ValueError, match="dictionary key"):
            lexicon.table(path, {key: 1})


def test_declensions_and_protected_names(recipe):
    lexicon = importlib.import_module("russian_lexicon")
    forms = lexicon.morphology({"красивая", "машина", "купил", "иванович", "ъщцфгш"})
    assert "transitive" in forms["купил"]
    assert "noun=машину" in forms["машина"]
    assert "adjective=красивую" in forms["красивая"]
    assert "noun-sing:машина" in forms["машину"]
    assert "ADJF:красивый" in forms["красивую"]
    assert forms["иванович"] == "-"
    assert "ъщцфгш" not in forms


def test_incompatible_inputs(recipe, tmp_path, monkeypatch):
    lexicon = importlib.import_module("russian_lexicon")
    assert "молоко" in lexicon.swipe_words(recipe.IOS)
    monkeypatch.setattr(lexicon, "SWIPE_SHA", "wrong")
    with pytest.raises(ValueError, match="vocabulary"):
        lexicon.swipe_words(recipe.IOS)
    tokenizer = {"model": {"vocab": {"[UNK]": 0, "[CLS]": 1, "[SEP]": 2}}}
    (tmp_path / "tokenizer.json").write_text(json.dumps(tokenizer))
    with pytest.raises(ValueError, match="special tokens"):
        lexicon.write_indexes(recipe.IOS, tmp_path, tmp_path)


def test_embedding_unpacking_and_dimensions(recipe, tmp_path, monkeypatch):
    """Feed a tiny packed row through the same nodes as the converted word embeddings."""
    import numpy as np
    import onnx
    import onnxruntime as ort
    from onnx import TensorProto, helper, numpy_helper

    graph = importlib.import_module("russian_graph")
    weight = TensorProto(name="weights", data_type=TensorProto.INT4, dims=[120138, graph.WIDTH])
    scales = numpy_helper.from_array(np.arange(1, 7, dtype=np.float32).reshape(1, 6), name="scale")
    node = helper.make_node("GatherBlockQuantized", ["weights", "ids", "scale"], [graph.OUTPUT])
    model = helper.make_model(helper.make_graph([node], "fixture", [], [], [weight, scales]))
    monkeypatch.setattr(onnx, "load", lambda _: model)

    class QuantizedFixture:
        def __init__(self, model, algo_config):
            self.model = model

        def process(self):
            pass

    monkeypatch.setattr(graph, "MatMulNBitsQuantizer", QuantizedFixture)
    ids = helper.make_tensor_value_info("ids", TensorProto.INT64, [1, 1])
    output = helper.make_tensor_value_info(graph.OUTPUT, TensorProto.FLOAT, [1, 1, graph.WIDTH])
    unpacking = helper.make_graph([], "unpack", [ids], [output])
    unpacking.node.extend(graph.word_embeddings(tmp_path, unpacking))
    packed = unpacking.initializer[0]
    assert list(packed.dims) == [120138, 384]
    assert packed.data_type == TensorProto.UINT8
    values = np.arange(graph.WIDTH, dtype=np.int8) % 16 - 8
    nibbles = values.astype(np.uint8) & 15
    pairs = nibbles[::2] | (nibbles[1::2] << 4)
    packed.CopyFrom(numpy_helper.from_array(pairs.reshape(1, -1), name="weights"))
    model_proto = helper.make_model(unpacking, opset_imports=[helper.make_opsetid("", 18)], ir_version=9)
    onnx.checker.check_model(model_proto)
    options = ort.SessionOptions()
    options.intra_op_num_threads = 1
    session = ort.InferenceSession(
        model_proto.SerializeToString(), options, providers=["CPUExecutionProvider"]
    )
    predicted = session.run(None, {"ids": np.array([[0]], dtype=np.int64)})[0]
    expected = values * np.repeat(np.arange(1, 7), 128)
    np.testing.assert_array_equal(predicted, expected.reshape(1, 1, -1))

    model.graph.initializer[0].dims[0] = 1
    with pytest.raises(ValueError, match="embedding dimensions"):
        graph.word_embeddings(tmp_path, unpacking)
