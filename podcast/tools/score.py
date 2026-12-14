"""UTMOS per file. Needs vclib.py (UTMOS22 + WavLM helpers) in VCLIB_DIR."""
import os, sys; sys.path.insert(0, os.environ.get("VCLIB_DIR", "."))
import vclib
for f in sys.argv[1:]: print(f, round(vclib.utmos(f),2))
