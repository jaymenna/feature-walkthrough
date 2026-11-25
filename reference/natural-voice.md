# Natural voice

The narration is read aloud by the Eric voice. It must sound like a person who
built the feature and is showing it to a colleague. It must never sound like an
AI wrote it. A listener who hears one AI phrase stops trusting the rest.

These rules come from two places: Jay Menna's lexicon (how Jay writes and talks)
and the Wikipedia page "Signs of AI writing"
(https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing). The approved
example is the Plaid bank connection walkthrough, natural voice version
(Jay, 2026-11-25): "This is much better."

## Sound like a person talking

- Use contractions: there's, don't, can't, it's, he's, that's, doesn't.
- Short sentences. One idea each.
- Plain words. Say "hits Save", "grabs the newest ones", "gets logged".
- Lead with the thing. "There's a new Plaid tile in Super Admin." Not "Super
  Admin gets a new Plaid tile, which allows..."
- Say "you" to the viewer.
- Words shown on the screen are said exactly as the screen shows them, even
  when they are formal. "The page says, You have not been granted access."

## Before and after (approved)

| AI-sounding | Natural |
|---|---|
| Super Admin gets a new Plaid tile. Only Principals of Underwriters Technologies see it. Other staff who can open Super Admin do not. | There's a new Plaid tile in Super Admin. Only Underwriters Technologies Principals see it. Other staff with Super Admin don't. |
| A Principal types the Plaid keys once and presses Save. | A Principal types in the Plaid keys once and hits Save. |
| Sam is an MGA Admin too, but Sam has not been granted Bank access. Sam's Money menu has no Bank Connection. | Sam's an MGA Admin too, but Sam doesn't have Bank access. So there's no Bank Connection in Sam's Money menu. |
| This is how the parts fit. The system asks the bank vault, and only the vault talks to Plaid. | Here's how it's wired. The system talks to the bank vault, and only the vault talks to Plaid. |
| The system can read the account. It can never move money. | The system can read the account. It can't move a dollar. |

## Banned words

Never use these. The swap is in brackets.

delve (look at), tapestry (mix), landscape (situation), underscore (show),
harness (use), illuminate (explain), facilitate (help), bolster (support),
realm (area), beacon (example), cacophony (noise), multifaceted (complex),
nuanced (subtle), pivotal (key), robust (solid), seamless or seamlessly
(smooth, easily), foster (build), leverage (use), paradigm (approach),
synergy (teamwork), testament (proof), vibrant, crucial (key), showcase
(show), streamline (speed up), empower (let), elevate (improve), unlock
(open), game-changer, cutting-edge, effortless or effortlessly, simply, just,
powerful, moreover, furthermore, additionally.

## Banned AI patterns (from Wikipedia "Signs of AI writing")

- **Fake-significance "-ing" tails.** "...ensuring your data stays safe",
  "...highlighting our commitment". End the sentence before the "-ing".
- **Puffed-up importance.** "A pivotal step", "a testament to", "plays a key
  role in". Say what it does.
- **"Not only X, but Y" and "It's not X, it's Y".** Say Y.
- **Groups of three for rhythm.** "Fast, simple and secure." Use three only when
  there really are three things (three names on a list is fine).
- **Signposting and summaries.** "Let's dive in", "In summary", "In
  conclusion", "It's important to note", "Here's the thing".
- **Synonym cycling.** Calling one thing "the list", then "the roster", then
  "the register". Use one name for one thing, the name the screen uses.
- **Em dashes and exclamation marks.** Use a full stop or a comma.
- **Brochure words.** "Nestled", "rich", "stunning", "boasts", "world-class".
- **Hedging and filler.** "Essentially", "basically", "in order to", "it's
  worth noting".

## The check

`scripts/check_template.sh` fails a page when its narration has a banned word,
a banned phrase, an em dash, an exclamation mark, or a stiff negative that a
person would say as a contraction ("do not", "does not", "is not", "cannot" and
the rest). "Have not" is allowed, because it often comes from words the screen
shows. Fix the line; do not change the check.

Before you make the Eric clips, also read every line out loud once. If a line
sounds like something nobody would say to a colleague, rewrite it.
