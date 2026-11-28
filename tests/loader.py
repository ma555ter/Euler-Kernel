import ctypes
import sys
from pathlib import Path

def load_kernel():
    ext = "dylib" if sys.platform == "darwin" else "so"
    lib_path = Path(__file__).resolve().parent.parent / "build" / f"libeuler.{ext}"
    return ctypes.CDLL(str(lib_path))
