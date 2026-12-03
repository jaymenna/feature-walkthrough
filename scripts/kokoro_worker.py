"""Speak lines with Kokoro. Started by make_voice_clips.py with the voice folder's own Python.

Reads one JSON object per line on stdin: {"text", "voice", "speed", "out"}.
Writes an MP3 to "out" and answers one JSON line on stdout. No network.
"""
import json
import sys
from pathlib import Path

import soundfile as sf
from kokoro_onnx import Kokoro


def main():
    model = Path(sys.argv[1])
    kokoro = Kokoro(str(model / 'kokoro-v1.0.onnx'), str(model / 'voices-v1.0.bin'))
    for line in sys.stdin:
        job = json.loads(line)
        try:
            samples, rate = kokoro.create(job['text'], voice=job['voice'], speed=job['speed'],
                                          lang='en-gb' if job['voice'].startswith('b') else 'en-us')
            sf.write(job['out'], samples, rate, format='MP3')
            answer = {'ok': True, 'seconds': round(len(samples) / rate, 1)}
        except Exception as e:
            answer = {'ok': False, 'error': '%s: %s' % (type(e).__name__, e)}
        sys.stdout.write('\n@@' + json.dumps(answer) + '\n')
        sys.stdout.flush()


if __name__ == '__main__':
    main()
