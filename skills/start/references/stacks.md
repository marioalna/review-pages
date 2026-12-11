# Stacks

The board needs two things from the app, whatever it is built with:

1. A folder whose files the development server hands out as they are, on the same address as the app. The board goes in a `_review` subfolder of it.
2. A list of the pages the branch touched, each with an address that loads.

A script builds the list for Rails. For everything else you work out the method once, during onboarding, and save it as a small script that belongs to the app. You only need the changed pages, not every route.

## Where static files live

| Stack | `serve_dir` | `serve_path` | Notes |
|---|---|---|---|
| Rails | `public/_review` | `_review` | |
| Laravel | `public/_review` | `_review` | |
| Next.js | `public/_review` | `_review/index.html` | Next serves the file, not the folder: open `/_review/index.html`. |
| Vite (React, Vue, Svelte) | `public/_review` | `_review/index.html` | Same as Next. |
| Nuxt, Astro | `public/_review` | `_review/index.html` | |
| SvelteKit | `static/_review` | `_review/index.html` | |
| Remix, React Router | `public/_review` | `_review/index.html` | |
| Django | a folder in `STATICFILES_DIRS` | `static/_review/index.html` | Served only with `DEBUG = True`. |
| Phoenix | `priv/static/_review` | `_review/index.html` | Add `_review` to `static_paths` in the web module, or it is not served. That is a change to the app: ask first, and do not commit it. |
| Express and similar | whatever `express.static` points at | depends | Read the server file. |
| Plain HTML site | `_review` in the site root | `_review/index.html` | Any static server works, such as `python3 -m http.server`. |

A front end and its API on two different ports are fine as long as the pages themselves come from one address. If sign-in happens on another address (a separate identity service), leave `password` out of the config and let the user sign in inside the frame.

## From changed files to pages

The method, whatever the stack. During onboarding you turn it into a script for the app at hand.

1. Find the changed files: `git diff --name-only --diff-filter=AM $(git merge-base <base_ref> HEAD)`, plus new files not yet added (`git ls-files --others --exclude-standard`, which leaves out what git ignores, the board included).
2. Keep the ones that are pages or are used by pages. Follow a changed component or partial up to every page that uses it; stop following when something is used by nearly every page (a layout, a base button) and tell the user that the change is global.
3. Turn each page into an address:
   - Routers that follow the file tree (Next.js `app/` and `pages/`, SvelteKit `src/routes/`, Nuxt `pages/`, Astro `src/pages/`, Remix `app/routes/`): the address is the file's path with the framework's own markers removed (`page.tsx`, `+page.svelte`, `index`, route groups in parentheses).
   - Routers written in code (Django `urls.py`, Laravel `routes/web.php`, Phoenix `router.ex`, Express): ask the framework for its route list if it has a command (`php artisan route:list --json`, `mix phx.routes`, `python manage.py show_urls` with django-extensions) and match each changed template to the handler that renders it.
4. Replace every dynamic segment (`[id]`, `:id`, `<int:pk>`) with the id of a real record that belongs to the test account. Query the development database for one. If there is none, keep the page with `"missing": "<segment name>"` so the board shows it as lacking a sample.
5. Give each page a `key` that will not change between runs: the route pattern is a good one (`app/invoices/[id]`, `invoices#show`).

The script prints the result in the shape given in `SKILL.md`. The same list of pages is repeated under each site, with that site's own record ids.

## Apps that render in the browser

The board checks each page by fetching its HTML. In an app that renders in the browser, that HTML is an empty shell, so:

- The page name comes from `label`, not from the page heading. Write good labels.
- "Loads fine" only means the server answered. Errors show when the page runs, so the pass in a real browser (step 4 of the skill) matters more here.
- The warning for selects with many options does not fire. Look for them in the code.

## Apps with no pages at an address

A native mobile or desktop app has nothing to put in a frame. This skill does not cover it yet. What still applies is the method: list the screens the branch changed, audit them against the app's rules, give the user proposals they can refuse one by one, and keep a record of what was applied in each round.
