---
name: feature-walkthrough
description: Use when someone wants to show a customer or stakeholder a feature that has not been built yet - a narrated, self-playing walkthrough of a proposed feature, styled to look like their real application, produced as one self-contained HTML file. Triggers on "/feature-walkthrough", "mock up this feature", "show them what it would look like", "demo a feature we haven't built", "feature request demo", "get approval on a feature".
---

# Feature walkthrough

Turn a codebase and a description of a proposed feature into a single HTML file that
plays a narrated walkthrough of that feature as if it already existed.

The output is one file. No build step, no dependencies, no server, no network calls.
The person you send it to double-clicks it and it plays.

## HARD RULE: screens come from the real app's source, never drawn by hand (Jay, 2026-11-11)

Every screen in a walkthrough is captured from the real application running from its
own source code: its real DOM, its real CSS as written, its real components, fonts,
colours and layout. A hand-drawn imitation (theme values plus your own CSS and markup)
is never allowed, however close it looks. Jay rejected hand-drawn walkthroughs on
2026-10-28 and again on 2026-11-11: "Make sure that you use the base code, the source
code, to use the styles, colors, and layout so it looks like it exactly comes from it."

How, for a React/Mantine app such as the system Convene Risk Partners uses:
1. Run the app locally from the branch that has the screens (a local server on a
   spare port, local database only). Never use live.
2. Open the real page with Playwright (headless, `--mute-audio`), abort every non-GET
   request so nothing is saved, and put made-up data in place. For a feature that is
   not built yet, render the parts that already exist elsewhere in the app (for example
   the Attento MTC component the new screen will reuse) with Playwright `page.route`
   answering the API with invented JSON, and capture that real component.
3. Freeze input values into attributes, remove every hidden option list
   (`.mantine-Combobox-dropdown, [role=listbox], [role=option]`, real names live there),
   then take the page's HTML and the Mantine modal portals.
4. Read the CSS as written (each stylesheet file and every `<style>` text), never
   `cssRules.cssText`. Keep `<html data-mantine-color-scheme="light">` and set
   `html { font-size: 16px }` in the walkthrough.
5. Only where the new feature adds something that exists nowhere yet, build it inside
   the captured page from the same captured Mantine classes, never from new CSS.
6. Checking the finished page stays static (check_template.sh, a JavaScript parse, curl),
   per the global no-sound rule, unless Jay asks in that message for it to be played.
7. Capture EVERY state of a reused component from the real app, never assemble one
   (Jay, 2026-11-11, Arch MTC document reading). For a Documents card that means: empty,
   drag-over (dispatch a real `dragenter` with a DataTransfer), each file added (set the
   real hidden file input; answer `POST /api/files/staging` with invented JSON), the real
   dialog (click its real button and take the `.mantine-Modal-root` portal), working
   (answer the job as `running`) and done (answer it as `done`). A dialog or alert put
   together from Mantine class names is a hand drawing, even when the classes are real.
   A button that needs a sign-in (Import from Outlook needs `window.__msalAccount`) is
   switched on with `addInitScript`, never drawn.
8. Splice into the template at the line that is exactly `<div id="stage">`. The template
   also says `<div id="stage">` inside a comment; cutting from there deletes the stage and
   the page shows only a giant logo (published that way on 2026-11-11). check_template.sh
   now fails such a page.
9. A captured Mantine modal inside the stage needs `.mantine-Modal-root` absolute with
   `inset: 0`, and `.mantine-Modal-overlay` / `.mantine-Modal-inner` absolute with
   `inset: 0; width: 100%; height: 100%`, or the dialog collapses to nothing.
10. Before publishing, look at the page: render the file with JavaScript disabled
   (Playwright `javaScriptEnabled: false`, `--mute-audio`; nothing on the page executes,
   so nothing can play) and check the stage and the first screen. When Jay asks for it to
   be played, play every step headless with `--mute-audio` and `speechSynthesis` removed,
   never press "Show me", and look at a picture of each step before giving the link.
   Screen states can also be checked in a harness page that holds ONLY the captured
   stage and the screen code (section 7, with `$`, `sleep`, `spotReveal` stubbed): no
   engine, no tour, no voice code, so nothing can play. Look at every spotlight target:
   a target below the fold (a table row) needs its own scroll in that step.

## LANDMINES: traps already hit, never hit again (Jay, 2026-11-11)

Whenever the cause of a broken walkthrough is found, add it here the same day, and add a
check for it to scripts/check_template.sh when it can be checked. Jay: "I'm tired of
encountering the same error over and over again."

1. **Giant logo, tour "1 / 1", nothing else on screen.** The builder found
   `<div id="stage">` inside the template comment and pasted the page into the comment.
   Splice only at the line that is exactly `<div id="stage">`; check_template.sh fails it.
   Hit on several Arch MTC walkthroughs on 2026-11-11, vehicle summary included.
2. **Open questions vanish from the review card.** The engine overwrites `#apSubtitle`
   with `textContent` at start. Put open questions in their own element after it;
   check_template.sh fails a page with markup inside `#apSubtitle`.
3. **Dialogs render transparent.** `<html data-mantine-color-scheme="light">` was lost;
   check_template.sh fails it.
4. **A captured page jumps to Workspace.** The line is switched off in the local database
   (other tabs change it). Switch it on inside the capture only, with Playwright
   `page.route('**/api/lines*')` returning the same answer with that line `enabled: true`.
   Never change the database for a capture.
5. **An open Select dropdown is not found.** Mantine's dropdown is `position: fixed`, so
   `offsetParent` is null. Find it by `[role=listbox]` and take its
   `.mantine-Popover-dropdown` parent. Mark the highlighted option with the real
   `data-combobox-selected` attribute, never a class of your own.
6. **`page.goto(..., { waitUntil: 'networkidle' })` never returns** on Convene (it polls).
   Use `load` plus a wait of 5 to 6 seconds.
7. **A card scrolls to the wrong place.** Convene cards report offsetTop 0. Scroll with
   getBoundingClientRect and leave about 190 px for the menu bar and the sticky page toolbar.
8. **A real component that is not on any page yet** (a `MessageAlert` with the new
   words): render it from source in a temporary Vite harness (a `wt-harness.html` plus
   one `.jsx` in the client folder that mounts the component in `MantineProvider`; run
   `npx vite --port <spare>`), capture its outerHTML, then trash both files. Never
   assemble it from class names.
9. **check_template.sh says "script does not parse" on a page fetched from try.undtec.com.**
   Cloudflare adds its own `<script>` before `</body>` of every served page, and the check
   reads it together with the page's script. The page is fine. Run the check on the local
   file, and prove the published copy is the same file with `sha256sum` on nodes-live.
10. **Rate on a captured quote page does nothing or shows "Not filled in: ...".** The
   page saves before it rates, so the local test policy needs every required field
   (County, Agency, Agent, Underwriter): fill them in the captured load answer
   (`page.route` on the quote GET), answer the save POST and the rate POST with invented
   JSON, and wait for the dialog's own text (`WITHIN GUIDELINES`), never for
   `.mantine-Modal-root` (one hidden root per modal is always in the page).
11. **The toolbar shows the test policy's old premium** ("$13,838 rated · decline").
   Set the stored rating fields (`rated_total_premium`, `rated_status`, `rated_reasons`,
   `rated_breakdown`) in the captured load answer to the invented figures too.
12. **A captured POWERS page looks a size too big.** `html { font-size: 16px }` (step 4 above)
   is right for Convene only. POWERS sets `html { font-size: var(--ut-text-size) }` (14px), so
   the override enlarges every rem. Check the captured CSS for its own `html` font-size first and
   add no override when it has one. Hit on the NEIU Agents Type badges walkthrough, 2026-11-11.
13. **The capture gets no API answers and the page stays blank.** `page.route('**/api/**')` also
   matches the Vite dev server's own source files (`/src/api/queryClient.ts`), so the app's code
   is answered with JSON. Route by pathname: `page.route((u) => u.pathname.startsWith('/api/'), ...)`.
   Hit on the same walkthrough, 2026-11-11.
14. **A spotlight target is "missing" though the words are on screen.** Mantine labels such as
   "ADMIN TOOLS" are written "Admin Tools" in the DOM and uppercased by CSS (`text-transform`).
   Match captured text case-insensitively (`/^admin tools$/i`). Also, a Convene-style page puts its
   AppShell header at `position: fixed`: to show a card below the fold, set the header to
   `position: absolute` in the stage and move `.mantine-AppShell-main` with `translateY`, never
   scroll the screen. Hit on the Treaty Oak API Call Log walkthrough, 2026-11-13.
15. **The spotlight lands on empty page after the page is moved.** A CSS `transition` on the moved
   `.mantine-AppShell-main` means spotReveal measures the target while it is still sliding, so the
   box is drawn where the card was. Move the page with `transition: none`. check_template.sh fails
   a page whose CSS gives AppShell-main a transform transition. Hit on the MPL revenue fields
   walkthrough, 2026-11-13 (four steps measured off screen in the harness check).
16. **A captured page still fetches from the internet.** The Convene Physical Address card holds a
   Google Maps `<iframe src="https://maps.google.com/...">` of the address, and other real pages can
   carry outside images. The walkthrough then fetches on open (or shows a blank frame offline).
   Remove the iframe (or any outside `src`) in the build step. check_template.sh fails a page with a
   `src="http..."` attribute. Hit on the A&E Core Risk leftovers walkthrough, 2026-11-13.
17. **The app logo is a broken image.** A captured `<img src="/quadscore.png">` (a path on the app's
   own server) shows nothing once the page is opened anywhere else. Embed it in the build step as a
   `data:` URI read from the app's `public/` folder. check_template.sh fails a page with an `<img>`
   whose src starts with `/` (and not `//`). Hit on the Quadscore Try AI Underwrite walkthrough, 2026-11-13.
18. **A policy screen opens at the top though the capture scrolled to the Program card.** Cloning the
   DOM loses every scroll position, and on Quadscore (Underwriters Technologies core) the policy page
   scrolls inside its own `overflow: auto` panel, not the window, so moving `.mantine-AppShell-main`
   or scrolling the screen does nothing. In `show()`, walk up from the target to the nearest
   ancestor with `overflow-y: auto|scroll` and a scrollHeight above its clientHeight, set its
   scrollTop, and reset it on the next show. A button in its loading state has no words, so find it
   through its card, not its label. Hit on the same walkthrough, 2026-11-13 (harness pictures showed it).
19. **Local-only chrome in a Quadscore capture.** The TanStack Query devtools button (a beach logo,
   `.tsqd-parent-container`), the underwriter alert bubbles (`.mantine-Affix-root` holding
   `.qs-alert-pill`, real counts), `href="blob:http://localhost..."` download links, and the user badge
   (written "Undtec" in the DOM, uppercased by CSS) all come from the local stand. Hide the first two
   with CSS in the build step, rewrite the links to `#`, and swap the badge text. check_template.sh
   fails a page with a visible `tsqd-parent-container` or a `localhost` link. Same walkthrough, 2026-11-13.
20. **The open dropdown shows another field's options** (New Business / Renewal under Issuing
   Company). Mantine keeps a hidden `[role=listbox]` for other Selects in the page, and
   `document.querySelector('[role=listbox]')` returns the first one, not the one just opened. Pick the
   listbox that holds the option you expect and has a height:
   `[...document.querySelectorAll('[role=listbox]')].find((x) => /Lloyds of London/.test(x.textContent) && x.getBoundingClientRect().height > 0)`.
   No static check can see it; the harness pictures did. Hit on the Excess issuing company
   walkthrough, 2026-11-13.
21. **The menu bar logo is blank on the second and later screens.** Each captured page carries the
   same inline logo SVG, whose colours are gradients found by id (`url(#linear-gradient2)`) from
   shared class rules (`.st0`). The browser uses the first element with that id in the document,
   and a gradient inside a hidden screen (`display: none`) draws nothing, so every screen but the
   first loses its logo. Renaming ids per screen does not help: the `.st0` rules are global and the
   last copy wins. Put one zero-size copy of the SVG's `<defs>` first in the stage
   (`<svg aria-hidden="true" style="position:absolute;width:0;height:0;overflow:hidden"><defs>...</defs></svg>`).
   check_template.sh fails a page whose first copy of a repeated gradient id sits outside such an SVG.
   Hit on the Excess primary line walkthrough, 2026-11-13.
22. **Every captured screen after the first shows on top of the others, and the board turns black.**
   React can put a `<button>` inside a `<button>` (the Nodes card header button holds the
   "AI: build checklist" button). The live DOM keeps it, but written out as HTML the parser closes
   the outer button early, one `</div>` too many closes the screen, and every later screen falls
   inside it, so `display: none` no longer hides them. Before taking `innerHTML`, turn each
   `<button>` that holds a button (and each `<a>` that holds a link or button, and each `<p>` that
   holds a block) into a `<div>` with the same attributes, then parse the HTML back with DOMParser
   and stop if the element count differs. check_template.sh fails a page with a nested `<button>`
   or `<a>`. Hit on the New Feature Request walkthrough (Nodes screens), 2026-11-17.
23. **A cropped picture of a PDF page is blank white.** macOS `sips -c H W --cropOffset 0 0` crops
   from the centre of the page (the offset is ignored), so the top of the page is lost. Crop with
   `pdftoppm -f N -l N -x 0 -y 0 -W <w> -H <h> -png`, and look at the picture before building.
   Hit on the Excess underlying schedule tower walkthrough, 2026-11-18.
24. **A captured open list (Autocomplete or Select) does not show under its box.** Appending the
   dropdown inside a field that sits in a table wrapper with `overflow: auto` (Convene's
   `cv-overflow-auto` around the Schedule of Underlying table) clips it to nothing. Append it to the
   screen itself and place it from the box's getBoundingClientRect, divided by the stage scale.
   Same walkthrough, 2026-11-18 (the harness picture showed an empty spot).
23. **The capture page never loads (`page.goto` times out) in a new worktree.** The worktree's
   `node_modules` was a symlink to the main folder's, which lacked packages main had added since
   (`vanilla-jsoneditor`, `js-beautify`), so Vite could not build the page. Never symlink
   `node_modules`: run `npm ci --ignore-scripts` in the worktree's `app/` (about 7 minutes), and read
   the Vite log for "could not be resolved" before capturing. Hit on the Excess submission upload
   walkthrough, 2026-11-18.
24. **A captured quote page shows the test policy's own State after made-up values were put in.**
   Setting a Mantine Select's input value in the live DOM does not last: the next React render (for
   example opening the Generate Quote dialog) puts the policy's value back, so the Kentucky firm
   showed "TX" and an empty County. Put Select values in the build step instead (replace the
   input's `value="TX"` and check the count), and look at the harness picture of that screen.
   Hit on the AMP state notices walkthrough, 2026-11-18.
25. **The build prompt posted in the channel shows as broken code blocks.** Slack splits a
   message near 4,000 characters, so a 4,444-character "part 1" became two messages, the second
   with no opening ``` . When Claude posts the build prompt itself (New Feature step 4c), keep every
   part under 3,800 characters, split between sections. Hit on the same walkthrough, 2026-11-18.
26. **The captured policy page is only a spinner (no cards, the kept card "missing").** The fixed
   5 to 6 second wait of landmine 6 is too short when the Mac is loaded (about 20 Vite builds from
   other tabs, load average near 100): after 8 seconds the page had not yet asked for
   `/api/policies/<id>`. Wait for the page's own text, not a fixed time
   (`await p.getByText(/^Line Details$/i).first().waitFor({ timeout: 60000 })`), and stop when a
   kept card is missing. Hit on the Excess primary line walkthrough, 2026-11-18.
27. **3,800 characters is not safe for landmine 25.** A 3,987-character part was still split in
   Slack. Keep each posted part under 3,500 characters and read the channel back after posting:
   each part must end with its closing ``` . Hit on the Excess price per $1M walkthrough, 2026-11-18.
28. **Re-Rate on a captured Convene quote page opens no Rating Results.** Two causes, both hit on the
   Excess price per $1M walkthrough, 2026-11-18. (a) The page capture removes the cards it does not
   keep, and a click after that sends no save or rate request. Capture a dialog on its own fresh page
   load, before any capture that changes the DOM. (b) A policy that already has a rated quote first
   opens "Rate this policy" (Adjust this quote / Create a second quote). Press its Continue button,
   then wait for the Rating Results dialog's own text inside `.mantine-Modal-content` (for example
   "Convene rate per $1M"). No static check can see it.
29. **The local API answers "could not load this policy" on every page.** Other tabs share the local
   database; when its connection slots are used up (`remaining connection slots are reserved`) or a
   migration holds a lock, every capture gets error answers. Check that
   `curl localhost:3001/api/health` says `ok` before a capture, and wait for it. Never stop another
   tab's server or query. Hit on the same walkthrough, 2026-11-18 (about 15 minutes lost).
30. **The JavaScript-off check (HARD RULE step 10) shows a blank stage and "1 / 1".** The build CSS
   hides every captured screen (`#stage .wt-scr { display: none }`) and only the tour shows one, so
   with the script off nothing is on the stage. It looks exactly like landmine 1 and hides a real
   fault. Add `#stage #scr-<first> { display: block; }` after the hiding rule. check_template.sh
   fails a page that hides `.wt-scr` with no `#scr-...` rule showing one. Hit on the clearance real
   matches walkthrough, 2026-11-18.
31. **The capture shows a "NotFoundError" stack from another worktree's server.js.** Another tab's
   capture server already held the port (3591, xs-tower-capture), so your own server could not
   listen and Playwright read the other one. Before starting yours, check the port is free with
   `lsof -nP -iTCP:<port> -sTCP:LISTEN` and pick an unusual one; once started, confirm with
   `lsof -p <pid> -a -d cwd` that the listener runs from your own worktree, and wait for
   "Convene API running at" in its log (the port answers 404 during the startup migrations).
   Hit on the Arch MTC certificate walkthrough, 2026-11-18.
32. **A captured Reports page shows real figures and real names.** The local Convene database is a
   copy of sandbox, so `/api/reports/kpis` and `/api/reports/breakdowns` answer with its real policy
   counts, GWP, carrier names and underwriter names. Answer both with fully invented JSON in the
   capture (`page.route`), never scaled real numbers. Also: in Mantine 9 a Select `data` item with a
   `group` key is read as an option group and crashes ("reading 'map'"); the Agencies Excel import
   wizard on main does this at Map Columns, so a capture of that step needs the `group` key stripped.
   Hit on the Sales Pipeline walkthrough, 2026-11-18.
33. **A captured hover pop-up (Mantine HoverCard or Popover) is missing from its screen.** Its
   inline `top` is measured from the top of the whole page (it uses absolute positioning), so on a
   page scrolled 2,300 px it lands far below the stage. Save its `getBoundingClientRect()` at
   capture and, in the build step, replace the inline `top`/`left` with those viewport values.
   Also: a Convene note row is as wide as its card, so `position="right-start"` opens off the
   right edge of the screen; look at the capture picture before building. No static check can see
   either; the harness picture did. Hit on the notes hover walkthrough, 2026-11-18.
33. **A captured dialog comes back empty, or a second dialog never shows.** (a) `.mantine-Modal-root`
   has no height of its own, so a "visible" filter on the root (`getBoundingClientRect().height > 0`)
   drops every dialog and the capture is an empty string. Filter on `.mantine-Modal-content` and take its
   `closest('.mantine-Modal-root')`. (b) A dialog opened from inside another can sit under it: each
   captured root carries its own `--mb-z-index`, and the stage keeps it. Read both roots' `--mb-z-index`
   before stacking them; if the inner one is lower it is also hidden in the real app (a real fault, say
   so). Hit on the confirm-before-close walkthrough, 2026-11-18: Draft Created (200) under Email Broker (1000).
33. **A ticked radio shows empty on one captured screen.** Each capture is a fresh page load, so
   Mantine gives the same Radio.Group the same `name` on every screen. The browser keeps only one
   ticked radio per name in the whole page, so every screen but the last loses its tick. Strip the
   `name` attribute from captured inputs in the build step. check_template.sh fails a page where a
   ticked radio name repeats. Hit on the new agency down payment walkthrough, 2026-11-18 (the
   harness picture showed "Down payment received" unticked with its fields filled in).
34. **A captured Bind dialog is cut off or loses its Bind button in the stage.** Capture at the
   stage size (1440 x 860), not 900 tall: the dialog's scroll position and its max-height (written
   in `dvh`) are measured at the capture viewport. Pin `.mantine-Modal-content` max-height to the
   captured pixel value in the build CSS, and restore each dialog's `scrollTop` from a
   `data-wt-scroll` attribute set at capture time. Same walkthrough, 2026-11-18.
35. **A captured TinyMCE editor (Email Signature) is an empty white box.** TinyMCE draws its text in
   an iframe whose document is not in the outerHTML. At capture time, remove the
   `[data-mce-bogus]` nodes, copy the iframe document into its `srcdoc` attribute
   (`'<!DOCTYPE html>' + doc.documentElement.outerHTML`) and remove its `src`. Embed any picture
   it shows as a `data:` URI. Hit on the Excess email signature walkthrough, 2026-11-13.
36. **A captured Mantine Menu dropdown (the name menu) sits in the wrong place or off screen.** It
   keeps the fixed `top`/`left` it was given in the capture viewport. Wrap it in a positioned
   element in the stage and set `.mantine-Menu-dropdown { position: static !important; }`. Same
   walkthrough, 2026-11-13.
37. **The menu bar says "Convene Risk Partners" on one screen and "Underwriters Technologies" on the
   next.** The menu bar shows the Underwriters Technologies default until `/api/branding` answers.
   Under load (load average near 170) the second and third page loads were captured before it did.
   Waiting for the list's own text is not enough: also wait for the brand
   (`await p.getByText('Convene Risk Partners').first().waitFor({ timeout: 90000 })`), and grep
   every captured screen for the brand name before building; every screen must say the same one.
   Hit on the unworked submission flag walkthrough, 2026-11-18 (the JavaScript-off picture showed it).
38. **A badge added beside a Policy List status is cut to "N..." and "NOT WORK...".** The Status
   column is about 120 px wide. Widen it in the capture copy (`MIN_WIDTHS.status` in
   policyListConfig.js) and put the same change in the build prompt (UX-031). Same walkthrough.
39. **The Google Address Lookup box shows gray "Loading address search..." on a captured screen.**
   A capture worktree has no `app/.env`, so `VITE_GOOGLE_PLACES_KEY` is empty, and the capture also
   blocks Google; the real `AddressAutocomplete` then stays disabled, which looks like a gray box
   that is not the real ready state. Start Vite with a placeholder key
   (`VITE_GOOGLE_PLACES_KEY=capture-stub npx vite ...`) and answer `maps.googleapis.com` in
   `page.route` with a stub script that defines `window.google.maps.places.Autocomplete`, so the box
   shows "Start typing an address..." and Google is never called. Hit on the gray address lookup
   walkthrough, 2026-11-18 (the first "before" picture looked already gray).
40. **A spotlight target is "missing" though its label is on screen (a field label with a required
   asterisk, a gear icon or a help span).** A finder that takes only leaf elements
   (`e.children.length === 0`) never finds "Reason Declined" or a "Claims-Made Tier" label once the
   label holds a `<span>` or an `<svg>` beside its text. Match the element's own text nodes instead:
   `[...e.childNodes].filter((c) => c.nodeType === 3).map((c) => c.textContent).join('').trim()`.
   The harness printed `SPOT MISSING` for three steps. Hit on the Claims-Made Tier walkthrough
   (task-issue-17), 2026-11-18.
41. **The "Watch the feature walkthrough" Need is asked of nobody.** New Feature step 3b shows
   `assignee_emails: ["jay@undtec.com"]`, but Nodes holds Jay under another address, so Nodes
   answered 201 with `unknown_emails` and `assignee_ids: []`. Take the node creator's email from
   `GET /api/v1/people` (match by name, never type it), and stop when `unknown_emails` is not empty:
   close that Need (`POST /api/v1/needs/<id>/close`) and raise it again. Hit on the Weekly User
   Activity walkthrough, 2026-11-18.
42. **A report preview in an `<iframe srcdoc>` cannot be scrolled to a section.** The Monday
   Management Report page sizes the iframe to the whole report (3,440 px), so scrolling its window
   does nothing. Move `.mantine-AppShell-main` to the section (read its place from
   `iframe.contentDocument`) and spotlight an empty, absolutely placed box over it in the screen.
   Same walkthrough, 2026-11-18 (the harness picture showed it).
43. **The whole stage vanishes in the harness (`#stage` not found, every screen "inside" a file
   row).** Setup code climbed from a Documents-card file name to its row "while the width is under
   600 px". Every screen but one is `display: none` at setup, so every width is 0, the climb ran
   past the screen to the stage, and `el.id = ...` renamed the stage itself. Never find an element
   by measuring it during setup; climb by structure (`closest('[title="Click to preview;
   double-click to open"]')` for a Convene file row) and never above `.wt-screen`. No static check
   can see it; the harness check (`document.getElementById('stage')`) did. Hit on the event
   invoices walkthrough, 2026-11-18.
44. **An invented row in a captured list shows the day before its date ("Mar 31, 2026" for
   2026-04-01).** The real rows carry timestamps from Postgres; a made-up row given a bare
   `'2026-04-01'` is read as midnight UTC and shown a day earlier in Central time. Copy the date
   value from a real row of the same answer (or give a full timestamp), and read the date on the
   capture picture. Hit on the London state factors walkthrough (Manage Rates), 2026-11-18.
45. **Rate on a captured quote page shows "X is required" on fields that hold values.** Under load,
   Rate was pressed before the policy's load answer reached the form, so the page checked an empty
   form and kept the red marks. Wait for a loaded value
   (`waitForFunction(() => [...document.querySelectorAll('input')].some((i) => /<made-up name>/.test(i.value)))`)
   plus a few seconds before pressing Rate, and use a local test policy that already has Agency,
   Agent and Underwriter (landmine 10). Same walkthrough, 2026-11-18.
46. **The menu bar logo is not the exact Underwriters Technologies drawing.** When the brand is left as
   "Underwriters Technologies", Convene's menu bar shows `assets/undtec_logo_default.svg`, a traced mint
   drawing (`viewBox='0 0 612 792'`), which breaks UX-034. In the build step, replace that `<img>` src
   with the exact charcoal mark. `/Users/jaymenna/DO AI WORK HERE /demo/fixlogo.py` does this. Hit on
   the sales demos (Chase It, Money and Bordereaux), 2026-11-19.
47. **A buyer-facing page names a customer in its source.** Captured app CSS carries comments such as
   "Convene Risk Partners colours", and the template's hidden email prompt holds Jay's mailbox address
   and a private file path. Strip `/* ... */` comments that name a customer, and remove the address and
   the path, before publishing a sales page. fixlogo.py and `demo/publish.sh` do this. Hit on the sales
   demos, 2026-11-19.
48. **The Bind dialog stays empty in a capture that aborts non-GET requests.** It runs
   `fetch(POST seed-subjectivities).then(() => fetch(bind-preview))`, so an aborted POST stops the
   chain. Answer non-GET requests with invented JSON (`{success:true}`) instead of aborting them. Also
   answer `/api/version` with the build's own `version.json`; any other answer covers the page with
   "A new build is ready". Money and Bordereaux sales demo, 2026-11-19.
49. **A captured Convene quote page never shows its form** ("Cannot read properties of undefined
   (reading 'toLowerCase')" in Mantine `defaultOptionsFilter`). An invented `/api/dropdown/*` answer
   used the wrong label key: issuing companies are `{id, carrier_name, city, st}`, not `name`. Copy
   each answer's shape from a real response first. Clearance sales demo, 2026-11-19.
50. **A capture-only Convene hash route shows the real Reports page.** `appHashRoutes.js` sends every
   hash that starts with `#/reports` to Reports. Give a capture page a hash that starts differently
   (`#/wt-reporting`). Reporting sales demo, 2026-11-19.
51. **Two apps' CSS on one page.** (a) Splitting a selector list on every comma breaks
   `:where(:not([data-disabled], :disabled))`, and the browser stops reading the CSS, so every screen
   loses its styles. Split only on top-level commas. (b) Convene uses a 16 px root and NEIU2 a 14 px
   root, both in rem: convert one app's rem values to px. (c) A rem or vh rewrite also changes base64
   `data:` text ("9vh" inside image data) and blanks the picture: skip `data:` addresses. (d)
   MapLibre pins sit inside `.maplibregl-canvas-container`. When a map is saved as a picture, replace
   only the `<canvas>`, or the pins vanish. Risk Intake sales demo, 2026-11-19.
52. **Sales demo, not a feature review.** For a buyer-facing demo (try.undtec.com/features/), hide the
   review card with CSS, end on a closing card that links to `/features/`, make the title card wait for
   "Show me" (no 7-second auto start), and show small subtitles when the voice is off. Reusable
   pieces are in `/Users/jaymenna/DO AI WORK HERE /demo/work-intake/` (`demo.css` SALES DEMO block,
   `hero.html`, `closing.html`, `salesChrome()` in `tour.js`). check_template.sh then fails only
   "SHORT NEXT_PROMPT", which is expected. Jay, 2026-11-19.
53. **The exact mark in the Convene menu bar is under the 20 px minimum.** The menu bar logo sits in a
   2rem square (`.brand-logo-svg`, inline width and height), so the 405 x 252 mark is drawn 32 x 19.9 px
   (UX-034 needs 20 px or more). Size the box and the mark to 51.4 x 32 px in the build CSS. fixlogo.py
   adds this rule. Measure it with JavaScript off (`demo/logosize.cjs`). Hit on six sales demos,
   2026-11-19.
54. **A comment strip deletes half the script.** Stripping `/* ... */` spans across the whole page also
   matched a glob such as `client/src/**/*.test.mjs` inside NEXT_PROMPT, and removed `CLIENT_CONTACT`,
   `ASSIGNEES` and `REVIEWER`. Strip CSS comments only inside `<style>` blocks (fixlogo.py now does),
   and run check_template.sh after every post-build step. Hit on the agents link bug walkthrough,
   2026-11-19.
55. **The `--say` pronunciations are lost.** `make_voice_clips.py --say` options ("OFAC=Oh-fack", "TPA=T P A")
   were recorded nowhere, so a later clip change had to recover them by matching clip hashes, and one
   clip could not be rebuilt. Write every `--say` option to `voice/say.txt` beside the clips (one per
   line) when the clips are first made, and pass them all again on every rerun. Hit on the sales demo
   narration rewrite, 2026-11-19.
56. **A sales demo gives a false impression.** It showed one line of business without saying the system
   works for any line, said a field "comes straight off" one document (buyers then assume hard mapping),
   and claimed an MVR pull the code does not have. Follow `/Users/jaymenna/DO AI WORK HERE /demo/BRIEF_honesty.md`
   and check every claimed outside pull with `git grep` on origin/main before narrating it. Jay, 2026-11-19.
57. **A captured screen loses its layout (the SQL Console table list fills the whole screen, no editor).**
   The CSS was read once, on the last page captured (Accounting Backups). Vite in dev injects a lazy page's
   CSS module (`SqlConsolePage.module.css`, classes such as `_tables_1qdbt_17`) only on that page, so
   screens from any other page had no rules for their own module classes. Read the CSS on EVERY captured
   page and keep the union in first-seen order (`collectCss()` in
   `QSV2/.claude/bulk-document-download-walkthrough/capture.cjs`). check_template.sh fails a page whose
   screens use a `_name_hash_N` class with no CSS rule. Hit on the Quadscore bulk document download
   walkthrough, 2026-11-19 (the harness picture showed it).
58. **A `git archive` copy of the CarePoint client will not install or start.** (a) The copied
   `app/package.json` declares workspaces (`client`, `server`) that are not in the copy, so `npm ci` in
   `app/client` fails with EUSAGE, and then `npm install` fails with "Cannot read properties of null
   (reading 'edgesOut')" (a peer-dependency bug). Leave `app/package.json` out of the copy (or rename it)
   and run `npm install --ignore-scripts --legacy-peer-deps` in `app/client`. (b) `npx vite` walked up to
   `/Users/jaymenna/DO AI WORK HERE /node_modules`, failed there, and wrote a `.vite-temp` folder outside
   the working folder. Start Vite as `./node_modules/.bin/vite --port <spare> --strictPort`, never `npx`.
   Hit on the Lawyers Mutual portal walkthroughs, 2026-11-20 (worked example:
   `/Users/jaymenna/DO AI WORK HERE /lmic/walkthroughs/`, screens written from CarePoint components in
   `cp-src/app/client/src/lmic/Screens.tsx`, then `capture.cjs` and `build.cjs`).
59. **One slide, tour "1 / 1", "Show me" does nothing.** Code in sections 6-8 that runs at load
   (an `(function () { ... })();` block, for example the "Voice off: small subtitles" block) called
   `$('tourVoice')`. `$` is a `const` declared later, in section 9 ENGINE, so the call threw
   "Cannot access '$' before initialization" and the whole script stopped. `node --check` cannot see
   it: the script parses. In code that runs at load above the ENGINE, use `document.getElementById`,
   never `$`, `sleep` or any other ENGINE helper; code inside functions that the tour calls later may
   use them. check_template.sh fails it. Hit on feat-pre-underwrite-paid-pull-hold, 2026-11-21.

60. **An open card on a captured Quadscore policy page is empty (the Property card shows only its
   header, and its fields are "not visible").** Headless Chrome leaves a Mantine `Collapse` at the start
   of its opening animation: the wrapper keeps `height: 0px; overflow: hidden; will-change: height`
   with `display: block`, so the card looks open (chevron up) but nothing inside it shows, and clicking
   the header closes it (`display: none`). Before the capture (and inside the DOM clone), set every
   `div[style*="will-change: height"]` that is not `display: none` to `height: auto; overflow: visible`.
   No static check can see it; the capture picture did. Hit on the Quadscore excess property
   walkthrough, 2026-11-21 (`QSV2/.claude/excess-property-walkthrough/capture.cjs`).
61. **A captured terminal (ttyd running Herdr) shows "nested herdr is disabled by default".** Claude
   Code runs inside a Herdr pane, so every program it starts inherits `HERDR_SOCKET_PATH`, `HERDR_ENV`,
   `HERDR_PANE_ID`, `HERDR_TAB_ID`, `HERDR_WORKSPACE_ID` and `HERDR_BIN_PATH`, and Herdr refuses to
   start. Start the capture server with `env -u` for each of them, use a separate session
   (`herdr --session wt-<name>`), and stop it afterwards (`herdr session stop wt-<name>`). Capture the
   terminal with ttyd's DOM renderer (`-t rendererType=dom`), or the screen is an empty canvas. A whole
   captured page from another program (oauth2-proxy, ttyd) goes in an `<iframe sandbox srcdoc>`, so its
   CSS cannot change the app's screens. Hit on the JVMX web terminal walkthrough, 2026-11-22
   (`Nodes/jvmx-web-terminal-walkthrough/capture.cjs`).
62. **The live ASSIGNEES pull answers 403 Forbidden from nodes.undtec.com.** Cloudflare refuses the
   Python `urllib` default User-Agent. Send `User-Agent: curl/8.7.1` with the Nodes and Gitea calls.
   Same walkthrough, 2026-11-22.
63. **A captured Convene policy page is only a spinner ("Cannot read properties of undefined (reading
   'length')").** Current main reads `GET /api/claim-desk/loss-history/:id` on the policy page, and the
   capture kit in `demo/work-endorsements/lib.cjs` answers it with a bare `{success:true}`. Answer it with
   `{success, total:{claimCount, open, incurred, paid, reserved, written, lossRatio}, years:[{..., claims:[]}]}`
   (see `demo/work-premium-history/data.cjs`). Hit on the Premium History sales demo, 2026-11-23.

64. **Every link on a try.undtec.com page answers 404.** try.undtec.com serves `/mockups/<project>/<name>`
   (no final slash) as the page itself, with no redirect to `<name>/`. A relative link (`system-wide/`,
   `../media/x.jpg`) then resolves one folder too high. Use absolute paths (`/mockups/<project>/<name>/...`)
   for every link, picture and audio file on a multi-page folder, and check each link from both address
   forms with curl. Hit on the Convene "New for the week of" pages, 2026-11-24.

65. **The captured menu bar, a docked panel or floated cards vanish once the page scrolls.** Fixed
   parts inside a scroll box that also carries a `transform` take that box as their containing block
   and scroll away with its content. Use two boxes: an outer `.wt-app` with the transform,
   `overflow: hidden` and the container query, and an inner `.wt-scroll` that scrolls. Hit on the
   Treaty Oak Notes side-panel walkthrough (Matt Young), 2026-11-17.
66. **A captured page at two widths in one stage.** Turn the captured `@media (min|max-width)` rules
   into `@container wtapp (...)` rules and give each `.wt-app` box `container-type: inline-size;
   container-name: wtapp`, so a 1440 box and an 1180 box each get their own layout. Same walkthrough.
67. **Playwright says "Executable doesn't exist" for a newer Chromium build.** Do not download one;
   pass `executablePath` to the installed `~/Library/Caches/ms-playwright/chromium_headless_shell-*/`
   binary. Same walkthrough.
68. **make_voice_clips.py says "Set ELEVENLABS_API_KEY".** The script is an old copy that uses the paid
   voice. Run `git pull` in the skill folder. The current script uses the free local Eric voice and needs
   no key. Never add an ElevenLabs key. Changed 2026-12-02.
69. **check_template.sh says "the page still holds a localhost address" though no captured link has one.**
   The check greps the whole page, so the plain word "localhost" in NEXT_PROMPT ("never use the real bank
   on sandbox or localhost") fails it. Write "a developer Mac" in the prompt instead. Hit on the Plaid bank
   connection walkthrough, 2026-11-24.
70. **The JavaScript-off picture shows a captured menu dropdown on the first screen.** A Menu portal
   spliced into the stage outside its screen (`screen + menu`) is not hidden by `.wt-screen` and draws
   over every screen until setup code moves it. Put the portal inside its own screen's `<div class="wt-screen">`
   in the build step. Same walkthrough, 2026-11-24.
71. **The capture script cannot be written or cannot find Playwright (NEIU).** (a) The Write hook
   refuses the scratchpad under `/private/tmp/...`; write the same folder as `/tmp/claude-501/...`.
   (b) In neiu2, Playwright is in `neiu2-repo/app/node_modules`, not in `app/client`; require it by
   full path and pass `executablePath` (landmine 67). (c) A NEIU flood quote capture needs no server:
   answer `/api/me` with a staff user and `/api/quotes/flood/meta` with `OPT` and `floodLimits()` from
   `server/lib/rating/flood/fields.ts` (copy the file, stub its `isEmail` import, run it with
   `node --experimental-strip-types`). Remove the `address-maps` pane ("Finding the address on the
   map...") and the "UT development" badge in the build step. Hit on the NEIU flood underwriting
   requirements walkthrough, 2026-11-24 (kit: `/Users/jaymenna/DO AI WORK HERE /NEIU/flood-uw-walkthrough/kit/`).
72. **The narration sounds stiff, like AI text.** Lines such as "Other staff who can open Super Admin do
   not" and "Sam has not been granted Bank access" passed every check but sounded written, not spoken.
   Follow `reference/natural-voice.md` (contractions, plain words, no banned words or AI patterns);
   `check_template.sh` now fails banned words, AI phrases, em dashes, "!" and stiff negatives in the
   tour text. Hit on the Plaid bank connection walkthrough, rewritten and approved by Jay, 2026-11-25.

Worked examples: docs/decline-at-intake-walkthrough.html and
.claude/arch-mtc-rating-basis-walkthrough/capture.cjs in the convene-app repo.

## What it produces

A page that opens with a card saying "this is what we think we heard", then plays
itself: a caption appears, a spotlight grows out of the caption onto the exact part
of the screen being described, and the screen actually moves — lists filter, panels
open, settings cycle through real values. The viewer can pause, step back and forward,
jump to any step, or replay. At the end it asks the only question that matters:
does this look right? Their answer comes back as copyable text, a downloadable file,
or a pre-filled email.

The point is to find out whether you understood the request **before** you build it.

## The controls the viewer gets

The transport bar along the bottom is part of the engine, so every walkthrough has
all of it without you writing a line:

| Control | What it does |
| --- | --- |
| Step dots, `◀` `▶` | Jump to any step, or move one at a time. |
| `Pause` / `Play` | Stops the tour where it is, and the narration with it. |
| `Replay` | Puts the mockup back to its opening state and starts again. |
| `1×` | Cycles the speed: 1×, 1.5×, 2×, 0.75×. |
| `Voice on` / `Voice off` | Reads the narration aloud. |
| Speaker | Mutes and unmutes without turning the narration off. |
| Slider | Sets the narration volume. Dragging it to zero is a mute. |

### The voice

**Every walkthrough uses the free "Eric" voice by default (Jay Menna, 2026-12-02).**
Eric is Kokoro voice `am_eric` at speed 1.18. It runs on your own machine, costs
nothing, and needs no account and no key. Never use ElevenLabs or another paid voice.
`make_voice_clips.py` installs the voice by itself the first time, in `~/kokoro`
(about 350 MB, one time). To install it ahead of time, run `bash scripts/setup_voice.sh`.
Set `KOKORO_HOME` to use another folder.

Ukrainian narration uses the free voice Oleksa (Piper `uk_UA-oleksa-high`; Jay Menna,
2026-12-03), also on your own machine with no account and no key. Use Oleksa only in
internal videos, never in a video for a customer. Pass `--voice oleksa`;
the first run installs it in `~/piper` (about 115 MB of voice files; `PIPER_HOME` changes
the folder). On a page with an English and a Ukrainian button, where each step has `en:`
and `uk:`, add `--field uk`: the clips go in `voice-uk/`, and you list them in the page
yourself. `--update-html` is for pages with one language.

Set `VOICE` in the CONFIG section to one of three values:

| `VOICE` | What the viewer hears |
| --- | --- |
| `'recorded'` (default) | A recorded Eric clip for every step, listed in `VOICE_CLIPS`. Older pages say `'elevenlabs'`, which plays the same way. |
| `'builtin'` | A voice already installed on the viewer's machine, so each viewer hears a different voice. Use it only when the person asks for it. |
| `'none'` | No voice. The tour paces itself and the voice controls are hidden. |

A page with `'recorded'` and no clips is silent. `check_template.sh` fails a
built page that has no clips, and fails one that uses `'builtin'`.

**Every step has its own narration.** There is no single long voice track. A step
starts its own sentence or clip, runs its screen, and waits for that narration to
end. Then there is a full **1.5-second** gap, and only then does the next step start.
The voice and the screen cannot drift apart, and a viewer who jumps to any step
hears that step's own narration.

**The tour plays 10% slower than the old 1x.** The engine applies one pace,
`VOICE_PACE = 0.9`, to the speaking rate, the recorded clips (pitch kept) and the
silent step timing. The speed button multiplies it.

**Recorded clips load a few steps ahead, one at a time.** For `'recorded'` the
player downloads one clip at a time, nearest first: the step on screen, then the
steps after it in order. The next two clips are always kept ready, and when there is
time it carries on up to eight steps ahead. It never loads the whole tour at the
start, and a clip that has arrived is kept, so stepping back does not download it
again. If the viewer jumps ahead, the clips for the new step and the two after it
come first. A clip that cannot play does not stop the tour: that step falls back to
its silent reading time.

To make the clips, run:

```
python3 scripts/make_voice_clips.py path/to/walkthrough.html --update-html --embed
```

It reads each step's `text` from `TOUR`, makes that sentence alone,
writes `voice/step-01.mp3`, `voice/step-02.mp3`, ... beside the page, and sets
`VOICE` and `VOICE_CLIPS` in the page. Run it again after you change a sentence: only
the changed steps are made again. `--say "TRIA=Tree-uh"` changes how a term is
spoken without changing the caption. `--voice` picks the voice (the default is
Eric). Add `--embed` to put the clips inside the page as `data:` URIs, so it stays
one file that plays with the network off; the clips still play one step at a time.

Browsers refuse to play sound until the viewer has interacted with the page, so the
voice switches itself on only when they press **Show me**, and that tap unlocks the
sound for the rest of the visit. If the intro card simply times out, the walkthrough
starts silent and the Voice button turns it on.

Speed applies from the next sentence, so the current one is not cut off.

**Because a viewer can jump to any step, every step must set up its own screen.**
Never write a step whose `run` depends on the step before it having run: put the
scene, the filters and the open panels that step needs inside that step.

## Every image lives inside the file

The file fetches nothing, so it may not reference one either. A logo, an avatar,
an icon or a screenshot goes in as **inline `<svg>`** or as a **`data:` URI**,
never as a path or a URL. An `<img src="logo.png">` works on your machine and
shows a broken-image icon on theirs, on the first screen, on a page whose whole
claim is that it needs nothing.

If you cannot embed an image, draw it. A wordmark set in the product's own type
beats a broken picture of one.

## What you need from the user

Exactly two things. Ask for both, then stop and wait.

1. **The codebase** — a path to the repository of the application the feature belongs to.
2. **What the feature should do** — in as much detail as they can give.

If they give you one and not the other, ask for the missing one. Do not start
without both. A walkthrough built without reading the codebase looks like a generic
template, and a walkthrough built from a one-line description shows the wrong feature.

## Procedure

### Step 1 — Read the codebase

This is the step that makes the result convincing, and it is the step that is
tempting to skip. Do not skip it.

Read `reference/reading-the-codebase.md` and follow it. You are extracting three
things: the real theme values, the real component shapes, and the real vocabulary.

Never invent a colour, a font, a field name, or a piece of domain terminology that
you could have read from the codebase instead.

### Step 2 — Say back what you understood, and wait

Before building anything, tell the user in plain language:

- which application this is, and how you can tell
- the visual style you extracted, naming the actual values
- what you believe the feature does, broken into three or four points
- the walkthrough you intend to script, as a numbered list of steps

Then stop and ask them to correct it. This costs one message and saves a rebuild.
It is also exactly what the intro card will say, so the work is not wasted.

Only continue once they confirm.

### Step 3 — Build the file

Copy `template/walkthrough-template.html` to a new file named for the feature and
fill in the five sections marked YOURS. They are numbered in the file:

1. **Theme tokens** — the values from step 1
2. **Mockup CSS** — the fake screen's styles, matching the real product's components
3. **Mockup markup** — the fake screen itself, replacing the placeholder entirely
4. **Mockup state** — fake data using the product's real vocabulary, plus `renderMockup()` and `resetMockup()`
5. **The tour** — the narration script

Read `reference/writing-the-tour.md` before writing the tour. The tour is the
difference between something people watch to the end and something they close.

Leave everything marked ENGINE alone. It is proven and it is not worth re-deriving.

Put the finished file wherever the user is working, not in a temporary directory.
Name it after the feature, for example `expiring-quotes-walkthrough.html`.

**The narration never sounds like AI text (Jay, 2026-11-25).** Before you make the
clips, check every step's `text` against `reference/natural-voice.md`: contractions,
plain words, no banned words, no AI patterns. Read each line out loud once and
rewrite any line that nobody would say to a colleague. `scripts/check_template.sh`
fails a page whose narration breaks these rules.

When the tour text is final, make the Eric voice clips. This step is required,
because without clips the page is silent:

```
python3 scripts/make_voice_clips.py path/to/walkthrough.html --update-html --embed
```

Run it again after every change to a step's `text`. Only the changed steps are made again.

### Step 4 — Check it actually runs

Do not hand over a file you have not seen work. Read
`reference/verifying.md` and run the checks there. At minimum, confirm the
JavaScript parses and the page renders with the spotlight on the right element.

### Step 5 — Hand it over

Tell the user the full path to the file and that they can open it by
double-clicking it or send it to anyone as an attachment.

**Every walkthrough goes up on try.undtec.com before you reply (Jay, 2026-11-09, HARD RULE).**
Never leave it only on the local drive. Path: `/var/www/mockups/<client>/<node channel name>/index.html`
on nodes-live (`root@159.203.67.106`). Nodes may already have made a placeholder there: `ls` the
folder first, then `scp` the finished page (and its `voice/` folder) over it. Never delete, move or
`rsync --delete` any file under `/var/www/try` or `/var/www/mockups` (TRY-001). Set a real
`<title>`, check the live URL returns 200 with curl, and give the full https URL in the reply,
not a local path. Read `reference/sharing-the-result.md` for the relay settings.

**Every walkthrough also saves its screens as pictures for the weekly client update (Jay,
2026-11-25, HARD RULE).** The weekly client update (Nodes runner, `runner/weekly/WEEKLY_PROMPT.md`
in undtec/nodes) reads these pictures to show each change. Without them it must build the
screens from nothing, and it failed on 8 of 15 Convene changes on 2026-11-25.
1. After the page is final, take one picture (PNG, 1600 px wide) of each screen that shows
   the NEW behavior, 2 to 5 pictures, with the changed spot in view. Render them from a harness
   page that holds only the captured stage and the screen code (HARD RULE item 10): no engine,
   no tour, no voice, so nothing can play. Never press "Show me".
2. Look at every picture. Invented names only: no real person, customer, company, policy
   number, phone, street address, and only `example.com` email addresses. No error line
   ("Could not load ..."). The menu bar shows the client's company name as on its own site.
3. Write `screens/screens.json` beside the pictures:
   `{"node": "<node channel name>", "screens": [{"file": "01.png", "caption": "<what it shows, one short sentence>", "shows": "new"}]}`.
   A picture of the behavior before the change has `"shows": "old"` (the weekly update skips it).
4. Publish them to the try-mockups repo on main, at
   `<client>/<node channel name>/screens/` (the same folder as the walkthrough, channel name
   without `#`), with the Gitea contents API and the token in `~/.config/nodes/gitea_token`.
   The weekly update lists the folders through that repo. Add or update only (TRY-001).
5. Check that `https://try.undtec.com/mockups/<client>/<node channel name>/screens/screens.json`
   answers 200, and each picture in it answers 200.

**NEXT_PROMPT is the entire build prompt followed by the entire test plan (Jay, 2026-11-09),
never one sentence.** Read `reference/next-prompt.md` before you set it. The Slack post has two
parts: the top is for the people in the channel (decision, assignee, comments, link), and the code
block is for the AI. The draft-email request is never in the post; the reviewer sees it on screen.

**Every review card has a checkbox at the bottom (Jay, 2026-11-09, permanent):** "Draft an email
to <CLIENT_CONTACT> for approval?" (set `CLIENT_CONTACT` and `CLIENT_EMAIL_SUMMARY` in CONFIG).
When it is checked, the reviewer's done screen shows a full prompt to paste into their own Claude
Code, which saves the email as a draft in their outgoing mailbox with the Underwriters Technologies
template, never sent. Nothing about it goes to Slack. Never remove the checkbox.

**Any email shown in a walkthrough is the person's own Google or Microsoft mailbox, not part of
Underwriters Technologies.** Draw it as their email app (Gmail or Outlook Drafts) in its own
window, labeled "Not part of Underwriters Technologies", never as a panel inside the system.

The review card (template version 2, `TEMPLATE_VERSION = 2` in CONFIG) has exactly
three choices: Approved, Approve with the following changes, Denied. It also has an
"Assign the node to" list, filled from `ASSIGNEES` (name → Slack user id; the list
hides when `ASSIGNEES` is empty), and `REVIEWER` pre-fills "Your name" with the node
creator. With `FEEDBACK_ENDPOINT`, `FEEDBACK_KEY`, `PAGE_PATH`, `WALKTHROUGH_URL` and
`NEXT_PROMPT` set, Send posts the decision to the relay, which posts it in the
node's Slack channel with the assignee, the link and the prompt in a code block.
`scripts/check_template.sh [page]` checks any page for all of this.

**`ASSIGNEES` is every Underwriters Technologies employee, pulled live every time (Jay, 2026-11-09).**
Never only the node creator, and never copied from memory or an old page. Pull
`GET https://nodes.undtec.com/api/v1/people?limit=200` with your key from `~/.config/nodes/api_key`
(read it in the shell, never print it), match each person to a Slack id by email with Slack
`users.list` (token in `~/.config/nodes/slack_bot`), and skip the service accounts (Edward Lloyd,
Post Man, Utility Account, Virtual People) and anyone with no Slack match. Names and Slack ids
only, never emails. Pull again right before each publish.

## Rules

**Never play a walkthrough on anyone's machine (Jay, 2026-11-09, HARD RULE).** The voice starts
when "Show me" is pressed and plays out loud. Never press it, never load a walkthrough in any
browser (headless or not) to "test" it, and never run the tour. Check a walkthrough only by
static means: `scripts/check_template.sh`, a JavaScript parse, and curl for the HTTP status and
title. If a browser test is truly needed, ask the person first and say it may play sound. When
the person needs to look at it, give the exact URL and stop.

**Fake the data, never the vocabulary.** Invent company names, amounts and dates.
Never invent what the product calls things. If the codebase says "policy" do not
write "record". If a status is "BOUND AND ISSUED" do not shorten it. Getting a
customer's own words wrong is what makes a mockup feel like it was made by someone
who was not listening.

**Fix the date.** Pin a constant `TODAY` in the file. A walkthrough that computes
dates from the real clock looks wrong a month later.

**Show the feature working, not the feature existing.** A step that says "here is the
new panel" is weak. A step that says "the list filters to exactly the four that need
you" and then filters the list is what sells it.

**Do not build the feature.** This is a drawing of a feature, not an implementation.
Never modify the codebase you were pointed at. Read from it only.

**It has to work on a phone.** Reviewers open the link on their phone, often
sideways. Keep the mockup markup inside `<div id="stage">` and size it with
`var(--sw)` / `var(--sh)`, never `100vw` / `100vh`. The engine draws the stage at
desktop size (`STAGE_MIN_W` x `STAGE_MIN_H`) and scales it down to fit, so nothing
runs off the side. If you paste in CSS captured from the real app, rewrite its
viewport units the same way and neutralise its width media queries, or the app
falls into its own mobile layout inside the scaled stage.

**One file, no dependencies.** No CDN links, no fonts fetched over the network, no
frameworks. It has to work on a laptop with no internet, opened from a file path,
possibly years from now. The one exception is the recorded voice: its clips may sit
in a `voice/` folder beside the page when the page is hosted. Send that folder with
the page, or use `--embed` when the page must travel as one file.

## Reference

- `reference/reading-the-codebase.md` — how to extract the theme, components and vocabulary
- `reference/writing-the-tour.md` — how to script a walkthrough people watch to the end
- `reference/verifying.md` — how to confirm the file works before you hand it over
- `reference/sharing-the-result.md` — optional: webhooks and hosting
- `template/walkthrough-template.html` — the engine, with the five slots
- `example/` — a complete worked example, with notes on why it is built the way it is
