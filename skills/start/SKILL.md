---
description: Builds a local review board with every page a branch added or changed, loaded live inside the running app and already signed in, next to the agent's own audit of each page as proposals the user can switch off. Use when the user wants to see, review or walk through all the pages of a finished piece of work.
disable-model-invocation: true
---

# Review pages

The user builds features with an agent and then has to check 30 or 40 new screens by hand. Signing in and finding where each page lives is the bottleneck. This skill removes it: one board lists every page the branch touched, shows the real app in a frame (buttons, forms and dropdowns work because it is the app), and carries your audit of each page as a list of proposals the user can switch off.

## How it works

The board is two static files copied into a folder the app already serves (`public/_review/` in most stacks). Being on the app's own origin is the whole trick: the browser does not block the frame, the board can fill and submit the sign-in form by itself, and it can fetch every page to check that it loads. No code is added to the app, and nothing here is committed.

The files of this skill are in `${CLAUDE_SKILL_DIR}` (the folder that holds this file):

- `assets/board.html` is the board. Never edit the copy inside the app; edit this one and rebuild.
- `scripts/pages_rails.rb` turns the branch diff into the list of pages for a Rails app. For every other stack you work that out once, during onboarding; `references/stacks.md` says how, and where the board goes in each stack.
- `scripts/build_board.py` copies the board and writes its `data.js`.
- `scripts/capture.js` and `scripts/capture_run.cjs` sign in and screenshot every page, for the "Before" view.
- `scripts/state_server.py` saves the user's notes and switched-off proposals to disk so you can read them.

This is a tool for a development machine. `build_board.py` refuses addresses that are not local, because the board holds test credentials.

## Onboarding: the first run in an app

The skill ships no knowledge of the user's app. The first time it runs in one, you study the app and write down what you learn, so that every later review is one command. This is your work, not the user's: read the code, try things against the running app, and ask only what the code cannot tell you.

What you learn goes in `.claude/review-pages.json`, in the folder the app is started from (in a monorepo, the app's own folder; run everything from there). `references/config.md` explains every key and `examples/` has three filled-in files. If the file exists, skip to the steps.

1. **How the app runs.** The command that starts it, its port, an address that answers when it is up, and the branch that work is compared against (`base_ref`: usually `origin/main`, or the local branch when the repo has no remote). Start the app now if it is not running; the next steps need it. Check that its port and the `state_port` you choose are free before writing them down.
2. **Where the board can live.** The folder the app serves as static files and the address it ends up at (`serve_dir`, `serve_path`; `references/stacks.md` lists the usual ones). Prove it: write a one-line file there and fetch it from the running app. If the app's router answers instead of the file, the folder or the address is wrong.
3. **Who signs in.** The hosts the app answers on and a test account for each, with the credentials from the seed data. `sites` has one entry for most apps and one per host for apps that serve each customer on its own subdomain. Leave `login` out for a public site. If the app signs in with something other than a form with a password (single sign-on, a magic link), leave `password` out: the board then asks the user to sign in once inside the frame and carries on by itself.
4. **How changed files become pages.** This is the part that differs most between apps, and the part to get right. Work out how this app goes from a changed file to an address that loads: which files are pages, how a shared piece (a partial, a component, a layout) leads to the pages that use it, how routes are declared, and where to find a real record of the test account for each id in an address. `references/stacks.md` has the method.
   Then make it repeatable. For Rails, the bundled script already does this: set `pages_command` to it. For anything else, write a small script for this app that prints the list as JSON, save it next to the config as `.claude/review-pages/list-pages.<ext>`, and set `pages_command` to the command that runs it. Write it for this app only, in the language the app already uses (Python if it has none); it does not need to handle cases the app does not have. Let it take a `REVIEW_SCOPE` regex over page keys, to list one part of the app. Make it skip files git ignores, or the board itself will be listed as a page once it exists. Run it against the current branch and compare its output with the diff by eye before trusting it.
   If the app is too irregular for a script to be worth it, leave `pages_command` out and write the procedure in `notes` instead, so the next run follows the same steps.
5. **How the app decides what looks right.** Find where its UI rules are written (`ui_rules`; leave the key out if there are none). Then ask the user the one question that is always asked, in one line: has this app already decided how its screens look, or are they still deciding? That sets `judge` (see below). For `"taste"`, also set `decisions_file` (`docs/design-decisions.md` unless the app has a better place); the file is created with the first decision.
6. **Keep it out of git.** Add `serve_dir`, `work_dir` and `.claude/review-pages*` to `.git/info/exclude` (not `.gitignore`, which is a tracked file), so the board and the test password never reach a commit. Tell the user they can commit the config and the page script instead if their team wants to share them and the password is only a seed value.
7. **Say what you found** in a few lines: how the app starts, which accounts, how pages are listed, and anything you could not work out. Then go on with the review; do not wait for approval unless something is missing.

Anything else a later run would have to rediscover (a feature flag to enable, a quirk of the test data) goes in `notes`. When a review shows that the page script or the config was wrong, fix them then, so the knowledge improves with use.

## Two ways to judge

- `"judge": "rules"`: the app has decided how things look and wrote it down, or the existing screens are a clear enough model. You audit against that and arrive with proposals; the user only switches some off.
- `"judge": "taste"`: the look is still being decided (a young product, a marketing site, a redesign). Here your opinion on style is noise. Your audit reports what is objectively wrong and what is inconsistent between pages, never "I would make this bigger". Objectively wrong means it fails whatever the style: errors, broken layout, missing translations, overflow on a phone, something that cannot be reached, opened or edited, a destructive action that does not ask first, a list that cannot cope with many records. Inconsistent means two pages do the same thing in two ways ("these three screens use a different button for the same action"). Write an inconsistency as a proposal that can be carried out: name the variant most of the app uses and propose aligning the others with it. If no variant is ahead, it is a question, not a proposal: ask it in the conversation. The user judges; the grid view is their main tool, so tell them to start there.
  When a note from the user is really a general rule ("I don't like this spacing", "buttons like this one everywhere"), ask once whether to apply it to every page where it occurs, apply it, and write it as one line in the file named by `decisions_file`: what was decided, the date, and an example page. Read that file at the start of every later review and audit against it. It is rewritten freely while the user keeps changing their mind. When it stops changing, suggest switching the app to `"rules"` with that file in `ui_rules`.

## Steps

1. **Prepare.** Read the config. Make sure the app is running (`start`, `health_url`) and its database is up to date. Check that each test account has data for the feature under review; an account created before the feature existed shows empty pages or bounces to the home page. Seed or enable what is missing in the local database and say what you changed.

2. **List the pages.** Run the app's `pages_command` (or follow the procedure in its `notes`) and save the output as `<work_dir>/pages.json`. This is the shape:
   ```json
   {
     "branch": "billing-redesign",
     "base": "origin/main",
     "sites": {
       "localhost:3000": {
         "key": "local",
         "email": "admin@example.com",
         "password": "seed-password",
         "pages": [
           { "key": "invoices#show", "group": "invoices", "label": "Invoice", "path": "/invoices/12", "missing": null }
         ]
       }
     }
   }
   ```
   The key of each site is its host as the browser shows it. `email` and `password` are null for a public site. A page `key` must stay the same across runs, because findings and notes hang from it, and two keys must differ in more than punctuation. `group` is the heading the page is listed under, `label` a fallback name (the board replaces it with the page's real heading), `path` an address from the root that loads with real sample records in place of ids.
   The bundled Rails script is run as `REVIEW_CONFIG=.claude/review-pages.json bin/rails runner "${CLAUDE_SKILL_DIR}/scripts/pages_rails.rb"`; it prints the JSON on one line among other output, so keep only that line. `REVIEW_SCOPE` is a regex (over controller paths in the Rails script) for when the user wants one module and not the whole branch.
   A page that needed a record and found none is listed with `missing` set to the name of the id: create a record, or point at one in that site's `sample_ids`.
   Check the list against the diff before trusting it. A change to a stylesheet, a layout or something used everywhere touches pages no script will list; pick the pages that show that change best, add them by hand, and say so.

3. **Keep the "Before".** The board has a Before / Now switch that swaps the live page for a screenshot of how it looked when the review started. Take those screenshots once, before the first fix, and never overwrite them in later rounds.
   First decide where the "Before" is. If nothing has been changed yet (you are about to fix what the audit finds), it is the app as it runs now. If the changes are already in the tree (a branch whose commits are the thing under review, or uncommitted fixes), the running app is the "Now", and the "Before" is in git: `git worktree add --detach <scratch dir> $(git merge-base <base_ref> HEAD)` for a branch, or `... HEAD` for uncommitted work. Copy into it what git does not carry (a credentials key, an `.env`, a SQLite file), start that copy with the app's start command on another free port, take the screenshots from it, then stop it and remove the worktree. It shares the database server with the real copy, so do this only when the changes add no migrations.
   Write a capture config with every page of `pages.json`; the ones that do not exist in the "Before" are skipped and reported:
   `{"out": "<absolute serve_dir>/before", "width": <capture_width>, "sites": [{"key", "base": "<address to screenshot>", "email", "password", "pages": [{"key", "path"}]}]}` (no `email` or `password` for a public site).
   Run it with `node "${CLAUDE_SKILL_DIR}/scripts/capture_run.cjs" <capture config> <dir>`, where `<dir>` holds `node_modules/playwright`. If the app does not have it, install it outside the app's own dependencies: `npm install --prefix <work_dir> playwright`, then `npx playwright install chromium` from `<work_dir>`. If you have a Playwright tool that runs code against a page and can write into the app's folder, you can instead fill `__CONFIG__` in `scripts/capture.js` and run that function.
   If screenshots are not possible at all, skip this step and tell the user the switch will be off.

4. **Audit before the user looks.** The point is that the user reviews your findings, not that they find the problems. Read the app's UI rules, then every changed page with the code behind it and its styles. Audit the whole page, not only its buttons: does it follow the patterns of the rest of the app, does it work with a thousand records (a plain select over a list that grows, lists without pagination or filters), can every record be opened, edited and removed, do destructive and bulk actions ask first, is the wording right. Where the written rules and what the rest of the app really does disagree, follow what the app does and say so. Check each finding in the code before you write it down.
   For 20 pages or more, hand the reading of the source to one subagent with the rules, the list of files and the output format, and keep the visual pass for yourself.
   Also load the pages in a browser once, to catch server errors, console errors and whatever only shows when rendered.
   In a `"taste"` app, everything in this step that is about whether the page works still applies; what you drop is every opinion about how it looks.

5. **Write the findings.** `<work_dir>/findings.json`: `{"findings": {"<page key>": [{"sev": "high|medium|low", "text": "...", "where": "file:line"}]}, "done": {}, "focus": []}`. Each `text` is one proposal the user can accept or reject on its own, in plain words for someone who has not read the code. `where` points at the place in the code; when a line number says little, quote a few words of the element instead.
   The board adds two kinds of line by itself, without a switch: a page that fails to load, and a select with more than 30 options. Do not repeat them; if one of its select warnings is harmless (a list of countries), say so in your summary.

6. **Build and hand over.** Start the notes helper in the background (use `python` where `python3` does not exist): `python3 "${CLAUDE_SKILL_DIR}/scripts/state_server.py" <work_dir>/state.json <state_port> <origin of each site>` (an origin is the address without a path, such as `http://localhost:3000`); it prints one line when it is listening. Then `python3 "${CLAUDE_SKILL_DIR}/scripts/build_board.py" .claude/review-pages.json <work_dir>/pages.json <work_dir>/findings.json`. Open the board yourself once, with whatever browser tool you have, to confirm it signs in and the pages load, then give the user the address with a short summary.

7. **Summarise by pattern.** When the same problem repeats across many pages, tell the user in the conversation as a short list of patterns with how many pages each one touches, and propose fixing those first. The user should hear "8 screens use a plain select for a list that will have thousands of rows" from you, not discover it page by page.

8. **Take the user's review.** Every proposal starts switched on. Before changing anything, read `<work_dir>/state.json`: under each site key, `pages[].rejected_findings` are the proposals the user switched off, `pages[].note` is what they wrote, and `pages[].pinned` marks the pages they pinned. Do not apply a rejected proposal and do not ask why. The user may also paste notes into the conversation or just say "do everything"; the file still decides what is off.

9. **Fix and loop.** Fix the repeated patterns first, then the rest. The board keeps two lists per page and the user must never have to guess which is which: "Already applied" (what changed since the "Before") and "Pending" (proposals not done yet, each with its switch). After each round, for every page you touched: move each fixed finding out of `findings` and into `done` (`"done": {"<page key>": [{"text": "what the user will now see, in plain words", "round": 1}]}`), record there too the changes that came from the user's notes or that you made without a prior finding, and number the round. Never leave an applied change in `findings`, and never delete one without recording it in `done`. A page with anything in `done` is labelled "changed". New proposals from a later round go in `findings` as usual. List the pages again if routes were added, rebuild, and tell the user which pages to look at. The first time you fix a new kind of problem, stop and let the user look before repeating that fix across many pages.

**Focus.** When the work narrows to a few pages, list their keys in `"focus"` in `findings.json` and rebuild: the board shows them first under "Pinned". The user can pin or unpin any page with its star, and their choice wins over yours. Update `focus` whenever the set of pages being worked on changes, and say which ones you pinned.

## When the review is over

When the user says they are done, or the branch is about to be merged or deployed: stop the notes helper and the app server if you were the one who started it, and delete `serve_dir` and `work_dir`. The board is untracked, so git will not carry it anywhere, but a deploy that copies the working folder (a container build, an rsync) would publish it together with the test password. Keep the config file and the page script; they are what make the next review one command.

## Rules

- Fix the pages, not the rule book: do not change the app's pattern documents or its shared design system unless the user asks. If a finding needs a pattern nobody has written, leave it and list it as a decision for the user.
- Before adding any element the page did not have (a back link, a switch, a new kind of button), find where the rest of the app already does it and copy that. If the app has no example, prefer not adding it; if it is needed, take the closest existing component as the model and tell the user it is new.
- A fix to a shared component changes screens outside the review. Say so explicitly.
- Everything you create while testing (records, sessions) stays in the local database; mention it.
- The board, `pages.json`, `findings.json` and `state.json` are never committed. The design decisions file of a `"taste"` app is the exception: it belongs in the repo.

## Known problems

- **The frame stays blank or a page is marked as forbidden in a frame.** The app sends `X-Frame-Options: DENY` or a `frame-ancestors 'none'` policy. `SAMEORIGIN` and `'self'` are fine. Do not change the app's security headers on your own: show the user where the header is set and ask whether to relax it to same-origin in development only.
- **The board cannot be reached.** The static folder is not served at the address you assumed, or the app's router catches the request first. `references/stacks.md` lists the usual folder for each stack.
- **Screenshots signed the user out of the board.** Cookies are shared across ports of the same host, so signing in to a second copy of the app replaces the session. Tell them to press the sign-in button on the board once.
- **`state.json` is empty.** The notes live in the user's browser until the board is loaded with the helper running. Ask them to reload the board once.
- **Full-page screenshots come out cropped.** The app scrolls inside a container instead of the page. Set `"fullPage": false` and a tall `"height"` in the capture config.
- **Something driven by element ids does nothing.** Ids must be unique within a page; a duplicated id fails silently.
- **States that only appear after an action** (a validation error, a locked record) have no address of their own. Reach them by hand in the frame, or list them for the user as things to try.
