"""Make one voice clip per tour step for a walkthrough page, free and on this machine.

Usage:
    python3 scripts/make_voice_clips.py path/to/walkthrough.html [options]

The voice is Eric (Kokoro "am_eric" at speed 1.18). It needs no account and no
key, and no text leaves the machine. The first run installs the voice with
setup_voice.sh (about 350 MB, one time). The script reads each step's `text`
from the page's TOUR and writes voice/step-01.mp3, voice/step-02.mp3, ...
beside the page. A step whose text has not changed since the last run is kept.

Ukrainian narration uses Oleksa (Piper "uk_UA-oleksa-high"), also free and local:
    python3 scripts/make_voice_clips.py page.html --voice oleksa
The first Ukrainian run installs it with setup_ukrainian_voice.sh. On a page with an
English and a Ukrainian button, where each step has en: and uk:, add --field uk.
Those clips go in voice-uk/.

With --update-html it also sets VOICE = 'recorded' and VOICE_CLIPS in the
page. With --embed, VOICE_CLIPS holds the clips as data: URIs instead of
paths, so the page stays one file that plays with the network off.

Options:
    --voice NAME         Kokoro voice, or oleksa for Ukrainian (default: am_eric)
    --speed N            speaking speed (default: 1.18; 1.0 for oleksa)
    --field NAME         the TOUR field to read, text, en or uk (default: text)
    --out DIR            where the clips go (default: voice/ beside the page, voice-uk/ with --field uk)
    --say TERM=SPOKEN    say TERM as SPOKEN in the audio only; repeatable
    --modkey WORD        what ${MODKEY} is read as (default: alt)
    --update-html        write VOICE and VOICE_CLIPS into the page
    --embed              with --update-html, embed the clips as data: URIs
"""
import argparse
import base64
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

DEFAULT_VOICE = 'am_eric'
DEFAULT_SPEED = 1.18
UKRAINIAN_VOICE = 'oleksa'
UKRAINIAN_SPEED = 1.0
HERE = Path(__file__).resolve().parent
MANIFEST = 'clips.json'

FIELD = r"""\b%s\s*:\s*(['"`])((?:\\.|(?!\1).)*)\1"""


def tour_texts(html, field='text'):
    """Return the `text` (or other field) of every TOUR step, in order."""
    start = html.find('const TOUR')
    if start < 0:
        raise ValueError('No "const TOUR" found in the page.')
    end = html.find('\n];', start)
    if end < 0:
        raise ValueError('The TOUR array in the page has no closing "];".')
    texts = []
    for quote, body in re.findall(FIELD % field, html[start:end], re.S):
        body = re.sub(r'\\(.)', r'\1', body)
        texts.append(re.sub(r'\s+', ' ', body).strip())
    if not texts:
        raise ValueError('The TOUR array in the page has no steps with %s.' % field)
    return texts


def spoken_text(text, say, modkey):
    """The sentence as it is spoken. The caption keeps the real words."""
    text = text.replace('${MODKEY}', modkey)
    for term, spoken in say:
        text = re.sub(r'\b%s\b' % re.escape(term), spoken, text)
    return text


def clip_name(index):
    return 'step-%02d.mp3' % (index + 1)


def text_hash(spoken, voice, speed):
    engine = 'piper' if voice == UKRAINIAN_VOICE else 'kokoro'
    return hashlib.sha256(json.dumps([engine, spoken, voice, speed]).encode('utf-8')).hexdigest()


class Kokoro:
    """The local voice. Installs itself the first time, then stays loaded for the run."""

    name, size, setup = 'Eric', '350 MB', 'setup_voice.sh'
    worker, home_key, folder = 'kokoro_worker.py', 'KOKORO_HOME', 'kokoro'
    files = ('kokoro-v1.0.onnx', 'voices-v1.0.bin')

    def __init__(self, voice, speed):
        self.voice, self.speed, self.proc = voice, speed, None

    def start(self):
        home = Path(os.environ.get(self.home_key) or Path.home() / self.folder)
        python = home / 'venv' / 'bin' / 'python'
        model = home / 'model'
        ready = python.is_file() and all(
            (model / f).is_file() for f in self.files)
        if not ready:
            print('Installing the %s voice in %s (about %s, one time).' % (self.name, home, self.size),
                  flush=True)
            if subprocess.run(['bash', str(HERE / self.setup)]).returncode != 0:
                raise SystemExit('The voice did not install. Read the lines above, then run this again.')
        self.proc = subprocess.Popen([str(python), str(HERE / self.worker), str(model)],
                                     stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                     text=True, encoding='utf-8')

    def fetch(self, spoken):
        if self.proc is None:
            self.start()
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / 'clip.mp3'
            self.proc.stdin.write(json.dumps({'text': spoken, 'voice': self.voice,
                                              'speed': self.speed, 'out': str(out)}) + '\n')
            self.proc.stdin.flush()
            for line in self.proc.stdout:
                if line.startswith('@@'):
                    answer = json.loads(line[2:])
                    if not answer['ok']:
                        raise RuntimeError('The voice could not make the clip. ' + answer['error'])
                    return out.read_bytes()
        raise RuntimeError('The voice stopped. Run scripts/%s, then run this again.' % self.setup)

    def close(self):
        if self.proc is not None:
            self.proc.stdin.close()
            self.proc.wait()


class Piper(Kokoro):
    """Oleksa, the local Ukrainian voice."""

    name, size, setup = 'Oleksa', '115 MB', 'setup_ukrainian_voice.sh'
    worker, home_key, folder = 'piper_worker.py', 'PIPER_HOME', 'piper'
    files = ('uk_UA-oleksa-high.onnx', 'uk_UA-oleksa-high.onnx.json')


def make_clips(texts, out_dir, voice, speed, say, modkey, fetch):
    """Write one clip per step into out_dir. Returns the clip paths in order."""
    out_dir.mkdir(exist_ok=True)
    manifest_path = out_dir / MANIFEST
    try:
        manifest = json.loads(manifest_path.read_text(encoding='utf-8'))
    except (OSError, ValueError):
        manifest = {}
    spoken = [spoken_text(t, say, modkey) for t in texts]
    paths = []
    for i, line in enumerate(spoken):
        name = clip_name(i)
        path = out_dir / name
        digest = text_hash(line, voice, speed)
        if manifest.get(name) == digest and path.is_file() and path.stat().st_size > 0:
            print('kept   %s  (text unchanged)' % name)
        else:
            audio = fetch(line)
            if not audio:
                raise RuntimeError('The voice made an empty clip for step %d.' % (i + 1))
            tmp = path.with_name(name + '.part')
            tmp.write_bytes(audio)
            os.replace(tmp, path)
            manifest[name] = digest
            print('made   %s  %s' % (name, line[:60]))
        paths.append(path)
    tmp = manifest_path.with_name(MANIFEST + '.part')
    tmp.write_text(json.dumps(manifest, indent=2, sort_keys=True), encoding='utf-8')
    os.replace(tmp, manifest_path)
    return paths


def clip_entries(paths, page_dir, embed):
    if embed:
        return ['data:audio/mpeg;base64,' + base64.b64encode(p.read_bytes()).decode('ascii')
                for p in paths]
    return [os.path.relpath(p, page_dir).replace(os.sep, '/') for p in paths]


def update_html(html, entries):
    """Set VOICE to 'recorded' and VOICE_CLIPS to the clip list."""
    voice_line = re.compile(r"^const VOICE = .*$", re.M)
    clips_line = re.compile(r"^const VOICE_CLIPS = \[.*?\];", re.M | re.S)
    if not voice_line.search(html) or not clips_line.search(html):
        raise ValueError('The page has no VOICE / VOICE_CLIPS lines. Build it from the '
                         'current template/walkthrough-template.html first.')
    listed = ',\n'.join('  ' + json.dumps(e) for e in entries)
    html = voice_line.sub(lambda m: "const VOICE = 'recorded';", html, count=1)
    return clips_line.sub(lambda m: 'const VOICE_CLIPS = [\n%s\n];' % listed, html, count=1)


def parse_say(values):
    pairs = []
    for v in values:
        term, sep, spoken = v.partition('=')
        if not sep or not term.strip() or not spoken.strip():
            raise SystemExit('--say needs TERM=SPOKEN, for example --say "TRIA=Tree-uh"')
        pairs.append((term.strip(), spoken.strip()))
    return pairs


def main(argv=None):
    ap = argparse.ArgumentParser(description='Make one free local voice clip per walkthrough step.')
    ap.add_argument('page')
    ap.add_argument('--voice', default=DEFAULT_VOICE)
    ap.add_argument('--speed', type=float)
    ap.add_argument('--field', choices=('text', 'en', 'uk'), default='text')
    ap.add_argument('--out')
    ap.add_argument('--say', action='append', default=[])
    ap.add_argument('--modkey', default='alt')
    ap.add_argument('--update-html', action='store_true')
    ap.add_argument('--embed', action='store_true')
    args = ap.parse_args(argv)

    page = Path(args.page).resolve()
    html = page.read_text(encoding='utf-8')
    if args.field != 'text' and args.update_html:
        raise SystemExit('--update-html works with the text field only. On a page with two '
                         'languages, put the clips in the page by hand.')
    ukrainian = args.voice == UKRAINIAN_VOICE
    if args.field == 'uk' and not ukrainian:
        raise SystemExit('Ukrainian text needs --voice oleksa.')
    speed = args.speed or (UKRAINIAN_SPEED if ukrainian else DEFAULT_SPEED)
    texts = tour_texts(html, args.field)
    out_dir = Path(args.out).resolve() if args.out else page.parent / (
        'voice-uk' if args.field == 'uk' else 'voice')

    engine = (Piper if ukrainian else Kokoro)(args.voice, speed)
    try:
        paths = make_clips(texts, out_dir, args.voice, speed,
                           parse_say(args.say), args.modkey, engine.fetch)
    finally:
        engine.close()
    if args.update_html:
        entries = clip_entries(paths, page.parent, args.embed)
        page.write_text(update_html(html, entries), encoding='utf-8')
        print('Updated %s: VOICE is recorded, %d clips listed.' % (page.name, len(entries)))
    elif args.field != 'text':
        print('\nThe %s clips for the page:' % args.field)
        print(json.dumps(clip_entries(paths, page.parent, args.embed)))
    else:
        print('\nPut these two lines in the page, or run again with --update-html:')
        print("const VOICE = 'recorded';")
        print('const VOICE_CLIPS = %s;' % json.dumps(clip_entries(paths, page.parent, False)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
