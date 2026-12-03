"""Speak Ukrainian lines with Piper. Started by make_voice_clips.py with the voice folder's own Python.

Same protocol as kokoro_worker.py. Piper runs as its own program; no network.
"""
import json
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from piper import PiperVoice, SynthesisConfig


def main():
    voice = PiperVoice.load(str(Path(sys.argv[1]) / 'uk_UA-oleksa-high.onnx'))
    for line in sys.stdin:
        job = json.loads(line)
        try:
            parts = list(voice.synthesize(job['text'], SynthesisConfig(length_scale=1 / job['speed'])))
            samples = np.concatenate([p.audio_int16_array for p in parts])
            rate = parts[0].sample_rate
            sf.write(job['out'], samples, rate, format='MP3')
            answer = {'ok': True, 'seconds': round(len(samples) / rate, 1)}
        except Exception as e:
            answer = {'ok': False, 'error': '%s: %s' % (type(e).__name__, e)}
        sys.stdout.write('\n@@' + json.dumps(answer) + '\n')
        sys.stdout.flush()


if __name__ == '__main__':
    main()
