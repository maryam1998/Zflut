"""Download the published ONNX model and make an int8 encoder. The published decoder is already int8."""
import pathlib
from huggingface_hub import snapshot_download
from onnxruntime.quantization import QuantType, quantize_dynamic

d = pathlib.Path(snapshot_download("asounimelb/whisper-small-ckb-onnx", local_dir="model",
    allow_patterns=["*.json", "README.md", "onnx/encoder_model.onnx*",
                    "onnx/decoder_model_merged_quantized.onnx*"]))
src, dst = d / "onnx/encoder_model.onnx", d / "onnx/encoder_model_int8.onnx"
# MatMul only: int8 Conv (ConvInteger) is slow or unsupported on many CPUs
quantize_dynamic(src, dst, weight_type=QuantType.QInt8, op_types_to_quantize=["MatMul"], per_channel=True)
dec = d / "onnx/decoder_model_merged_quantized.onnx"
mb = lambda p: p.stat().st_size / 1e6
print(f"published : encoder {mb(src):.0f} + decoder {mb(dec):.0f} = {mb(src) + mb(dec):.0f} MB")
print(f"compressed: encoder {mb(dst):.0f} + decoder {mb(dec):.0f} = {mb(dst) + mb(dec):.0f} MB")
