# review-pages

**Your agent built 40 screens this afternoon. Now you have to look at them.**

`review-pages` is a skill for coding agents. When a feature is finished, it puts every page the branch changed on one local board, live and already signed in, with the agent's proposed fixes next to each page.

![Every page a branch changed, as live thumbnails](docs/grid.png)

## The problem

Writing screens with an agent is fast. Checking them is not: sign in, remember where each page lives, click through, repeat for every account, then describe to the agent what is wrong on which page. With 5 pages that is fine. With 40 it is the slowest part of the work.

## How a review goes

It is a back and forth between you and your agent, with the board in the middle.

| | Who | What happens |
|---|---|---|
| 1 | **You** | Finish a feature and run the skill. |
| 2 | **Agent** | Finds the pages the branch touched, audits each one against how your app does things, and opens the board. |
| 3 | **You** | Walk the pages in the real app. Switch off the proposals you do not want. Write a note where you see something else. |
| 4 | **You** | Back in the chat: "do it". |
| 5 | **Agent** | Reads your switches and notes from disk, makes the changes, and tells you which pages to look at again. |
| 6 | **You** | Compare Before and Now. Repeat from 3 until you are happy. |

You never explain why you rejected something, and you never describe where a page is.

## The board

![The board, with its four parts labelled](docs/board.png)

- **Live pages, not screenshots.** It is your running app in a frame: buttons, forms and dropdowns work. Desktop, tablet and phone widths.
- **Proposals with a switch.** All on by default. Switch off the ones you do not want.
- **Applied and pending, kept apart.** Each page shows what already changed, round by round, and what is still only proposed.
- **Patterns first.** When the same problem repeats, the agent says so up front: "8 screens use a plain dropdown for a list that will have thousands of rows".
- **Pinned pages, filters and a grid** for when there are many.

### Before and Now

A screenshot of how each page looked when the review started, one key away from the live page.

![Before and Now of the same page](docs/before-now.gif)

## Install

As a Claude Code plugin:

```
/plugin marketplace add marioalna/review-pages
/plugin install review-pages@marioalna
```

Then, in your app, run:

```
/review-pages:start
```

<details>
<summary>Or as a plain skill, with a shorter command</summary>

The folder name you copy it to becomes the command, here `/review-pages`:

```
git clone https://github.com/marioalna/review-pages
cp -r review-pages/skills/start ~/.claude/skills/review-pages
```

</details>

The skill only runs when you call it. It costs no context in the sessions where you do not use it.

## The first time in an app

The skill knows nothing about your app, so the first run is an onboarding that the agent does by itself. It reads your code to learn:

- how the app starts,
- where it can serve the board from,
- which test accounts exist,
- how a changed file leads to a page with an address,
- where your UI rules are written.

It asks you only what the code does not say, and saves what it learned in `.claude/review-pages.json`. From then on a review is one command.

## See it before installing

The repo carries a made-up invoicing app with its board already built:

```
git clone https://github.com/marioalna/review-pages
cd review-pages/demo
python3 -m http.server 8000
```

Open http://localhost:8000/_review/index.html. Notes are not saved to disk in the demo.

## Two ways to judge

| Your app | What the agent does |
|---|---|
| Has decided how its screens look | Audits against your rules and existing screens, and arrives with proposals. You veto. |
| Is still finding its look | Reports only what is broken or inconsistent. You judge, and your general remarks ("buttons like this one everywhere") are written to a design decisions file that the next review is checked against. |

## What it works with

The board does not care what your app is built with. What changes is how the list of changed pages is worked out.

| Stack | List of changed pages |
|---|---|
| Rails | A bundled script: changed views, followed through partials to the pages that render them, matched to routes and filled with real records. The most exercised path. |
| Any other web stack | Worked out by the agent during onboarding and saved as a small script next to the config. The skill carries the method, and where the board goes in Next.js, SvelteKit, Nuxt, Astro, Vite, Laravel, Django, Phoenix, Express and plain HTML. |
| Native mobile and desktop apps | Not supported: there is no page to put in a frame. |

<details>
<summary>Details: sign-in, frames, single-page apps</summary>

- **Sign-in.** A form with a user field and a password is filled in automatically. With single sign-on or magic links you sign in once inside the frame and the board carries on.
- **Several hosts.** An app that serves each customer on its own subdomain gets one board per host, each with its own test account.
- **Apps that forbid frames.** Detected and reported. The agent asks before touching a security header.
- **Apps that render in the browser.** They work, but the automatic checks see less, because the HTML the server sends is an empty shell.
- **Changes that are only CSS or a layout** touch pages no script can list. The agent adds the pages that show the change best.

</details>

## How it works

The board is two static files copied into a folder your app already serves, such as `public/_review/`. Because it lives on the app's own address, the browser lets it frame the app, sign in through the normal form and check that each page loads. Nothing is added to your code and nothing is committed.

## Safety

- It is a tool for your own machine. It only builds for local addresses, because the board holds the password of a test account.
- The board is never committed, and the skill deletes it when the review is over.
- The helper that saves your notes listens on `127.0.0.1` only and accepts requests only from your app's address.

## Requirements

- A web app that runs locally and serves static files from a folder.
- Python 3, for small scripts with no dependencies.
- For Before screenshots: a Playwright tool connected to the agent, or Node.js. Without either, the board works and the Before switch stays off.

## What is in the repo

```
skills/start/
  SKILL.md              the instructions the agent follows
  assets/board.html     the board: one file, no build step
  scripts/              page lister for Rails, board builder, screenshots, notes helper
  references/           where the board goes per stack, how to list pages, config keys
  examples/             config for a Rails app, a Next.js app and a static site
demo/                   the sample app and its board
```

## License

MIT
