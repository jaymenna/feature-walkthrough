#!/usr/bin/env bash
# Checks the walkthrough template (or any page built from it) for the version-2 review card:
# three choices (Approved / Approve with the following changes / Denied), an assignee list,
# the relay settings, a send timeout, and a script block that parses.
# Usage: scripts/check_template.sh [path-to-html]   (default: template/walkthrough-template.html)
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
FILE="${1:-$HERE/template/walkthrough-template.html}"
fail=0
need() {
  if grep -qF -- "$1" "$FILE"; then echo "ok      $1"; else echo "MISSING $1"; fail=1; fi
}
absent() {
  if grep -qF -- "$1" "$FILE"; then echo "PRESENT $1 (must be gone)"; fail=1; else echo "ok      no $1"; fi
}
need 'Approve with the following changes'
need '>Denied<'
need 'id="apAssign"'
need 'id="apDraftEmail"'
need 'const CLIENT_CONTACT'
need 'const ASSIGNEES'
need 'const REVIEWER'
need 'const FEEDBACK_ENDPOINT'
need 'const FEEDBACK_KEY'
need 'const PAGE_PATH'
need 'const WALKTHROUGH_URL'
need 'const NEXT_PROMPT'
need 'const TEMPLATE_VERSION = 2'
need 'submission_id'
need 'Not posted to Slack'
need "reject:'DENIED'"
absent 'data-v="changes"'
absent 'const WEBHOOK_URL'
# a built page (not the template) must carry the entire prompt and test plan, not one sentence
case "$FILE" in
  */template/*|template/*) ;;
  *)
    plen=$(python3 - "$FILE" <<'PYEOF'
import re,sys
s=open(sys.argv[1]).read()
m=re.search(r"^const NEXT_PROMPT\s*=\s*(.*?)^const ",s,flags=re.S|re.M)
print(len(m.group(1)) if m else 0)
PYEOF
)
    if [ "${plen:-0}" -ge 1500 ]; then echo "ok      NEXT_PROMPT holds the whole prompt and test plan ($plen characters)"; else echo "SHORT   NEXT_PROMPT is $plen characters; it must be the entire prompt and test plan (reference/next-prompt.md)"; fail=1; fi
    ;;
esac
# the script block must parse
tmp="$(mktemp -t wt_check).js"
awk '/<script>/{c=1; next} /<\/script>/{c=0} c' "$FILE" > "$tmp"
if node --check "$tmp" 2>/dev/null; then echo "ok      script parses"; else echo "BROKEN  script does not parse"; node --check "$tmp" 2>&1 | head -5; fail=1; fi
# code that runs at load above the ENGINE must not call $ before the ENGINE declares it:
# the script stops and the tour shows "1 / 1" (landmine 59, 2026-11-21)
early=$(python3 -I -c '
import re, sys
s = open(sys.argv[1]).read()
cut = s.find("const $ = (id)")
if cut < 0: sys.exit()
top = s[:cut]
bad = []
for m in re.finditer(r"^\((?:function\s*\(\)|\(\)\s*=>)\s*\{.*?^\}\)\(\);", top, re.M | re.S):
    if re.search(r"(?<![\w.])\$\(", m.group(0)): bad.append(top[:m.start()].count("\n") + 1)
for m in re.finditer(r"^\$\(", top, re.M): bad.append(top[:m.start()].count("\n") + 1)
print(" ".join(map(str, sorted(set(bad)))))
' "$tmp")
if [ -z "$early" ]; then echo "ok      no load-time \$() call above the ENGINE"; else echo "BROKEN  code that runs at load calls \$() before the ENGINE declares it (script lines $early); use document.getElementById there"; fail=1; fi
rm -f "$tmp"
# the real stage element must survive (2026-11-11: a builder cut from the comment that
# mentions <div id="stage">, the stage was lost, and the page showed only a giant logo)
stages=$(grep -c '^<div id="stage">$' "$FILE")
if [ "$stages" = 1 ]; then echo "ok      one <div id=\"stage\"> element"; else echo "BROKEN  found $stages <div id=\"stage\"> lines; the stage element is missing or doubled"; fail=1; fi
# the comment that names the stage must still be closed
if grep -q 'inside <div id="stage">: the stage is what scales' "$FILE"; then echo "ok      stage comment intact"; else echo "BROKEN  the template comment above the stage was cut; the stage was probably spliced from the wrong place"; fail=1; fi
# captured Mantine screens need the light colour scheme on <html>
if head -3 "$FILE" | grep -q 'data-mantine-color-scheme="light"' || ! grep -q 'mantine-' "$FILE"; then echo "ok      light colour scheme (or no Mantine screens)"; else echo "BROKEN  captured Mantine screens but <html> has no data-mantine-color-scheme=\"light\""; fail=1; fi
# the engine overwrites #apSubtitle with textContent, so any markup put inside it vanishes
# (2026-11-11: open questions were put there and never showed)
if grep -qE '<div class="ap-sub" id="apSubtitle">[^<]*</div>' "$FILE"; then echo "ok      review subtitle holds no markup"; else echo "BROKEN  #apSubtitle holds markup; the engine replaces it at start, so put open questions in their own element after it"; fail=1; fi
# hidden captured screens need one shown before the tour runs (landmine 30, 2026-11-18)
if grep -qE '\.wt-scr \{[^}]*display: *none' "$FILE" && ! grep -qE '#scr-[A-Za-z0-9_-]+ \{ *display: *block' "$FILE"; then echo "BROKEN  every .wt-scr is hidden and no #scr-... rule shows the first; with JavaScript off the stage is blank (add #stage #scr-<first> { display: block; })"; fail=1; else echo "ok      first captured screen shows before the tour"; fi
# a moved page must jump, not slide: spotReveal measures at once (landmine 15, 2026-11-13)
if grep -qE 'AppShell-main[^{]*\{[^}]*transition:[^};]*transform' "$FILE"; then echo "BROKEN  .mantine-AppShell-main has a transform transition; the spotlight measures mid-slide (use transition: none)"; fail=1; else echo "ok      moved page has no sliding transition"; fi
# the page fetches nothing: no outside src (landmine 16, 2026-11-13: a captured Google Maps iframe)
if grep -qE 'src="https?://' "$FILE"; then echo "BROKEN  the page has an outside src (for example a captured Google Maps iframe); remove it in the build step"; fail=1; else echo "ok      no outside src"; fi
# a root-relative <img src="/..."> is a broken picture off the app's own server (landmine 17, 2026-11-13)
if grep -qE '<img[^>]* src="/[^/]' "$FILE"; then echo "BROKEN  an <img> src starts with / (a path on the app's server); embed it as a data: URI"; fail=1; else echo "ok      no root-relative img src"; fi
# local-only chrome left in a capture (landmine 19, 2026-11-13)
if grep -q 'localhost' "$FILE"; then echo "BROKEN  the page still holds a localhost address (a captured link or blob URL); rewrite it in the build step"; fail=1; else echo "ok      no localhost address"; fi
if grep -q 'tsqd-parent-container' "$FILE" && ! grep -q 'tsqd-parent-container[^{]*{[^}]*display: *none' "$FILE"; then echo "BROKEN  the TanStack Query devtools button is captured and not hidden"; fail=1; else echo "ok      no visible query devtools button"; fi
# a gradient id repeated across captured screens draws only from its first copy; that copy must be a
# zero-size defs SVG that is never hidden (landmine 21, 2026-11-13: the logo was blank on later screens)
grad=$(python3 -I - "$FILE" <<'PY'
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()
bad = []
for gid in sorted(set(re.findall(r'<(?:linearGradient|radialGradient)[^>]*\sid="([^"]+)"', s))):
    hits = [m.start() for m in re.finditer(r'\sid="' + re.escape(gid) + '"', s)]
    if len(hits) < 2:
        continue
    svg_open = s.rfind('<svg', 0, hits[0])
    if 'width:0;height:0' not in s[svg_open:s.find('>', svg_open)].replace(' ', ''):
        bad.append(gid)
print(' '.join(bad[:5]))
PY
)
if [ -z "$grad" ]; then echo "ok      repeated gradient ids start in a zero-size defs SVG"; else echo "BROKEN  gradient ids repeated across screens with no zero-size defs copy first ($grad); later screens draw a blank logo"; fail=1; fi
# a <button> inside a <button> (React builds it; HTML cannot hold it) makes the parser close the
# outer one early, so every later screen ends up inside this one and the stage looks broken
# (landmine 22, 2026-11-17: a captured Nodes card header held the "AI: build checklist" button)
nest=$(python3 -I - "$FILE" <<'PY'
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()
s = re.sub(r'<script>.*?</script>', '', s, flags=re.S)
bad = 0
for tag in ('button', 'a'):
    depth = 0
    for m in re.finditer(r'<(/?)%s(?=[\s>])' % tag, s):
        if m.group(1):
            depth = max(0, depth - 1)
        else:
            if depth: bad += 1
            depth += 1
print(bad)
PY
)
if [ "${nest:-0}" = 0 ]; then echo "ok      no <button> or <a> nested in another"; else echo "BROKEN  $nest <button> or <a> nested inside another; the parser closes the outer one early and later screens fall inside it (turn the outer one into a <div> in the capture)"; fail=1; fi
# two ticked radios with the same name (one per captured screen) make the browser untick all but the
# last one in the whole page, so an earlier screen shows its choice unticked
# (landmine 33, 2026-11-18: the "Down payment received" radio showed empty on the new agency walkthrough)
rad=$(python3 -I - "$FILE" <<'PY'
import re, sys
from collections import Counter
s = open(sys.argv[1], encoding='utf-8').read()
s = re.sub(r'<script>.*?</script>', '', s, flags=re.S)
names = Counter()
for m in re.finditer(r'<input\b[^>]*>', s):
    t = m.group(0)
    if re.search(r'type="radio"', t) and re.search(r'\schecked(?:[\s=>/])', t):
        n = re.search(r'\sname="([^"]*)"', t)
        if n: names[n.group(1)] += 1
print(sum(1 for v in names.values() if v > 1))
PY
)
if [ "${rad:-0}" = 0 ]; then echo "ok      no ticked radios share a name across screens"; else echo "BROKEN  $rad radio name(s) ticked on more than one screen; the browser unticks all but the last (strip the name attribute in the build step)"; fail=1; fi
# every CSS-module class used on a captured screen (Vite names them _name_hash5_N) must have its rule in the
# page's CSS. Vite injects a lazy page's module CSS only on that page, so CSS read from another page lacks it
# and the screen loses its layout (landmine 57, 2026-11-19: the SQL Console table list filled the whole screen)
modcss=$(python3 -I - "$FILE" <<'PY'
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()
a, b = s.find('\n<div id="stage">\n'), s.find('</div><!-- /stage -->')
if a < 0 or b < 0:
    print(''); sys.exit()
css = ''.join(re.findall(r'<style>(.*?)</style>', s, re.S))
cls = set(re.findall(r'\b(_[A-Za-z][A-Za-z0-9]*_[a-z0-9]{5}_\d+)\b', s[a:b]))
print(' '.join(sorted(c for c in cls if '.' + c not in css)[:5]))
PY
)
if [ -z "$modcss" ]; then echo "ok      every CSS-module class on the screens has its CSS"; else echo "BROKEN  CSS-module classes on the screens have no CSS ($modcss); collect the CSS on every captured page, not only the last one"; fail=1; fi
# the voice is the free local Eric by default (Jay Menna, 2026-12-02): a built page must not use
# the browser voice, and a 'recorded' page ('elevenlabs' is the old name) must list its clips, or it plays silent
if grep -qE "^const VOICE = '(recorded|elevenlabs)';" "$FILE"; then echo "ok      VOICE is recorded clips (Eric)"
elif grep -qE "^const VOICE = 'none';" "$FILE"; then echo "ok      VOICE is none (no narration, by request)"
else echo "BROKEN  VOICE is not 'recorded'; every walkthrough uses the Eric voice unless the person asks otherwise"; fail=1; fi
case "$FILE" in
  */template/*|template/*) ;;
  *)
    if grep -qE "^const VOICE = '(recorded|elevenlabs)';" "$FILE" && grep -qE "^const VOICE_CLIPS = \[\];" "$FILE"; then
      echo "BROKEN  VOICE_CLIPS is empty, so the page is silent; run scripts/make_voice_clips.py <page> --update-html --embed"; fail=1
    elif grep -qE "^const VOICE = '(recorded|elevenlabs)';" "$FILE"; then echo "ok      voice clips listed"; fi ;;
esac
# the narration must sound natural, never like AI text (Jay, 2026-11-25; reference/natural-voice.md)
voicebad=$(python3 - "$FILE" <<'PY'
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()
a = s.find('const TOUR = [')
b = s.find('\n];', a)
if a < 0 or b < 0:
    print(''); sys.exit()
lines = [t.replace("\\'", "'") for t in re.findall(r"text:\s*'((?:\\'|[^'])*)'", s[a:b])]
words = r"delve|tapestry|landscape|underscores?|harness|illuminate|facilitate|bolster|realm|beacon|cacophony|multifaceted|nuanced|pivotal|robust|seamless(?:ly)?|foster|leverage|paradigm|synergy|testament|vibrant|crucial|showcase|streamline|empower|elevate|unlock|game-changer|cutting-edge|effortless(?:ly)?|simply|just|powerful|moreover|furthermore|additionally|essentially|basically|nestled|boasts|world-class"
phrases = r"not only|let's dive|dive in|in summary|in conclusion|it's important to note|it's worth noting|in order to|plays a (?:key|vital|crucial) role|ensuring|highlighting|underscoring|showcasing"
stiff = r"do not|does not|did not|is not|are not|was not|were not|will not|would not|could not|should not|cannot|can not|has not"
out = []
for n, t in enumerate(lines, 1):
    for kind, pat in (('word', words), ('phrase', phrases), ('stiff negative', stiff)):
        m = re.search(r"\b(?:%s)\b" % pat, t, re.I)
        if m: out.append("step %d %s '%s'" % (n, kind, m.group(0)))
    if '—' in t or ' -- ' in t: out.append("step %d em dash" % n)
    if '!' in t: out.append("step %d exclamation mark" % n)
print('; '.join(out[:6]))
PY
)
if [ -z "$voicebad" ]; then echo "ok      narration sounds natural (reference/natural-voice.md)"; else echo "BROKEN  narration sounds like AI text: $voicebad; rewrite the lines with reference/natural-voice.md"; fail=1; fi
if [ "$fail" = 0 ]; then echo "PASS $FILE"; else echo "FAIL $FILE"; fi
exit $fail
