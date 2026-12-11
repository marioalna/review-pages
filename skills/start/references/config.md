# Config keys

`.claude/review-pages.json`, one per app. `examples/` has filled-in files for a Rails app, a Next.js app and a plain static site.

| Key | Meaning |
|---|---|
| `base_ref` | The branch the work is compared against. The pages listed are the ones changed since the current branch left it. |
| `start`, `health_url` | How to start the app in development and an address that answers when it is up. |
| `serve_dir` | Folder, relative to the app, where the board is written. The app must serve it as static files. |
| `serve_path` | The address of the board under each site's `url`. |
| `work_dir` | Folder for `pages.json`, `findings.json` and `state.json`. Keep it out of git. |
| `state_port` | Local port for the helper that saves notes. Use a different one per app if two boards are open at once. |
| `capture_width` | Width in pixels of the "Before" screenshots, 1440 by default. The live page is drawn at the same width. |
| `judge` | `"rules"` or `"taste"`. See `SKILL.md`. |
| `ui_rules` | Files that say how the app's screens should look. Read before auditing. |
| `decisions_file` | Where design decisions are written down in a `"taste"` app. |
| `title_selectors` | CSS selectors tried in order to find each page's name. Default: `main h1`, `h1`, `main h2`. |
| `sites[].key` | Short name for this address. State and screenshots are stored under it. |
| `sites[].url` | The address of the app. Must be local unless `allow_remote` is true. |
| `sites[].login` | `email` and `password` of a test account. Add `selectors.user` when the user field is not found by itself. Leave `login` out for a public site, or `password` out to sign in by hand. |
| `sites[].sample_ids` | Ids to put in place of dynamic segments: `"<page key>:<segment name>": id`. |
| `pages_command` | The command that prints the list of changed pages as JSON. Set during onboarding: the bundled Rails script, or a script written for this app and kept in `.claude/review-pages/`. |
| `notes` | Free text for the next run: flags to enable, where the seeds are, quirks. |

Read only by `scripts/pages_rails.rb`:

| Key | Meaning |
|---|---|
| `rails.scope` | Regex over controller paths. Limits the list to one part of the app. |
| `rails.models` | Controller path to model name, for controllers whose name does not match their model. |
| `rails.keep_locale_paths` | Routes that start with a locale (`/es/...`) are skipped as duplicates unless this is true. |
| `sites[].record_scope` | Column values that say which records belong to this site (`{"account_id": 1}`), used to pick sample ids. |
