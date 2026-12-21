"""Prepare the on-device Russian edit tagger. The 120,138-row embedding table dominates size."""

from pathlib import Path

import numpy as np
import onnx
import onnxruntime as ort
from numpy.typing import DTypeLike
from onnx import TensorProto, helper, numpy_helper
from onnxruntime.quantization import QuantType, quantize_dynamic
from onnxruntime.quantization.matmul_nbits_quantizer import (
    DefaultWeightOnlyQuantConfig,
    MatMulNBitsQuantizer,
)
from onnxruntime.quantization.onnx_model import ONNXModel

TABLE = "m.encoder.embeddings.word_embeddings.weight"
OUTPUT = "/m/encoder/embeddings/word_embeddings/Gather_output_0"
WIDTH = 768
BLOCK = 128


def word_embeddings(original: Path, graph):
    """Store two signed nibbles per byte. Expand only this sentence's embedding rows."""
    config = DefaultWeightOnlyQuantConfig(
        block_size=BLOCK, is_symmetric=True, op_types_to_quantize=("Gather",), bits=4
    )
    job = MatMulNBitsQuantizer(model=onnx.load(original), algo_config=config)
    job.process()
    result = job.model.model if isinstance(job.model, ONNXModel) else job.model
    if not isinstance(result, onnx.ModelProto):
        raise TypeError("Expected an ONNX model after quantization")
    quantized = result.graph
    weights = {t.name: t for t in quantized.initializer}
    lookup = next(node for node in quantized.node if OUTPUT in node.output)
    table, indices, scale = lookup.input
    weight = weights[table]
    if weight.data_type != TensorProto.INT4 or list(weight.dims) != [120138, WIDTH]:
        raise ValueError("Unexpected word embedding dimensions")
    weight.data_type = TensorProto.UINT8
    weight.dims[1] //= 2
    graph.initializer.extend([weight, weights[scale]])
    nodes = []

    def constant(name, value, dtype: DTypeLike = np.int64):
        key = "embedding_" + name
        graph.initializer.append(numpy_helper.from_array(np.asarray(value, dtype=dtype), key))
        return key

    def op(kind, *inputs, output=None, **kwargs):
        key = output or f"unpack_{len(nodes)}"
        nodes.append(helper.make_node(kind, list(inputs), [key], **kwargs))
        return key

    packed = op("Gather", table, indices, axis=0)
    factors = op("Gather", scale, indices, axis=0)
    axis = constant("last", [-1])
    low = op("BitwiseAnd", packed, constant("mask", 15, np.uint8))
    high = op("BitShift", packed, constant("shift", 4, np.uint8), direction="RIGHT")
    both = op("Concat", op("Unsqueeze", low, axis), op("Unsqueeze", high, axis), axis=-1)
    signs = op("BitwiseXor", both, constant("flip", 8, np.uint8))
    signed = op("Sub", op("Cast", signs, to=TensorProto.FLOAT), constant("bias", 8, np.float32))
    blocks = op("Reshape", signed, constant("blocks", [0, 0, WIDTH // BLOCK, BLOCK]))
    scaled = op("Mul", blocks, op("Unsqueeze", factors, axis))
    op("Reshape", scaled, constant("width", [0, 0, WIDTH]), output=OUTPUT)
    return nodes


def convert(source: Path, scratch: Path, output: Path) -> None:
    original = source / "model.onnx"
    reduced = scratch / "int8.onnx"
    quantize_dynamic(
        original,
        reduced,
        op_types_to_quantize=["MatMul", "Gather"],
        weight_type=QuantType.QInt8,
        per_channel=False,
    )
    model = onnx.load(reduced)
    graph = model.graph
    remaining = [t for t in graph.initializer if not t.name.startswith(TABLE)]
    del graph.initializer[:]
    graph.initializer.extend(remaining)
    nodes = []
    for node in graph.node:
        if OUTPUT + "_quantized" in node.output:
            nodes.extend(word_embeddings(original, graph))
        elif OUTPUT not in node.output:
            nodes.append(node)
    del graph.node[:]
    graph.node.extend(nodes)
    # BitwiseAnd and BitwiseXor require ONNX opset 18.
    model.opset_import[0].version = 18
    onnx.checker.check_model(model)
    mixed = scratch / "mixed.onnx"
    onnx.save(model, mixed)
    options = ort.SessionOptions()
    options.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_BASIC
    options.optimized_model_filepath = str(output / "model.ort")
    options.add_session_config_entry("session.save_model_format", "ORT")
    options.intra_op_num_threads = 4
    ort.InferenceSession(str(mixed), sess_options=options, providers=["CPUExecutionProvider"])
