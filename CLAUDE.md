# CLAUDE.md

## What this is

Stint: a project management workspace. The same web code ships two ways: as a website (Vercel, from `dist/`) and as a Mac app (Tauri, in `src-tauri/`, wrapping the Vite build in macOS's built-in WebKit view). Plain JavaScript ES modules and CSS, bundled by Vite. No UI framework, no backend.

Data starts as an empty workspace (`blank()` in `src/data/seed.js`); setup (`A.startFresh`) runs at launch whenever `S.prefs.name` is empty, so a new install or a setup quit midway always resumes it. `seed()` in the same file is a full demo workspace for screenshots and UI testing, not loaded by default. Every top-level key in `seed()` must also exist in `blank()` (enforced by `test/blank.test.js`), because pages that read a missing key crash on a fresh install.

The app was renamed from Gr8r Studio to Stint. The `localStorage` key `gr8r.v2` and the Tauri bundle `identifier` (`com.dcdunk.gr8rstudio`) deliberately keep the old name: changing either one orphans every user's saved data. Clearing that key starts setup again.

## Commands

```bash
npm install
npm run dev            # http://localhost:5173, hot reload
npm run build          # production build into dist/
npm run lint           # ESLint
npm run format:check   # Prettier, check only (npm run format writes)
npm test               # node --test test/*.test.js (single file: node --test test/blank.test.js)
npm run mac:dev        # Mac app window with hot reload (needs Rust: ~/.cargo/bin)
npm run mac:build      # unsigned .app + .dmg in src-tauri/target/release/bundle/
```

CI runs `lint`, `format:check`, `test` and `build` on every push to main and every PR, so run all four before calling a change done, and verify UI changes in the running dev server. Node 22 (`.nvmrc`).

In dev builds, `window.__stint` exposes `{ S, D, A, go, render }` for debugging from the browser console.

## Architecture gotchas

- State lives in one mutable store `S` (`src/core/store.js`). Call `save()` after mutating persisted state. `render()` rebuilds the whole shell from `S` on every change: change `S`, then call `render()`.
- Markup never binds listeners directly: elements declare `data-a` / `data-in` / `data-blur` and `src/actions/events.js` delegates to the action table `A`. Other `actions/*.js` modules add handlers to `A` as an import side effect, so a new module must be imported in `src/main.js` after `actions/actions.js`, in dependency order.
- Layers: dependencies point downward. `core/` and `data/` import nothing else from the app; rendering folders (`ui/`, `shell/`, `components/`, `pages/`, `views/`, `overlays/`, `features/`) render HTML from state; `actions/` mutate state and re-render.

**Mac app (Tauri).** Regenerate bundle icons from `src-tauri/icons/app-icon.svg` with `npx tauri icon src-tauri/icons/app-icon.svg`, then delete the generated `android/`, `ios/` and `Square*` files. `LOGO` in `src/core/icons.js` and `public/favicon.svg` are the same artwork without the grid padding. Beyond the stock template, the Rust side holds only the bridge to the user's `claude` CLI (`claude.rs`) and the local MCP server for it (`mcp.rs`). `trafficLightPosition.y` in `tauri.conf.json` is not a literal pixel offset; check alignment with the "Home" breadcrumb visually after changing it or `--topbar-h`. Desktop-only CSS lives at the end of `src/styles/shell.css`. Fonts are bundled via `@fontsource` (no network) so the app looks identical offline.

**Research.** Competitor comparisons (`research` and `comparison` routes). Rules live in `src/core/research.js` and are tested in `test/research.test.js`: a yes/partial/no finding needs a source, Claude can't write the user's column or overwrite hand edits. A research run uses `claude_send` with `research: true`, which adds WebSearch and WebFetch and restricts tools to the comparison ones, in both `src-tauri/src/claude.rs` and `answerMcp`. Web pages are untrusted, so a run has its own session and can never reach task or project tools; keep that separation when adding tools. Only one Claude process runs at a time, so `start_research` queues a run that starts after the chat reply ends. Links from findings go through `A.rOpen` and `safeUrl`, not plain hrefs.

## Conventions

- **Icons:** call `ic('name')` with any Lucide icon name. The `virtual:icons` plugin in `vite.config.js` scans `src/**/*.js` for quoted kebab-case Lucide names and bundles only those, so a name built dynamically (string concatenation) will not be found; keep icon names as literal strings somewhere in source.
- **Dropdowns:** write a plain `<select class="select">`; `src/ui/select.js` renders the styled menu and keeps the native element as the source of truth.
- **Layout:** every page edge uses `var(--gutter)` so headers, toolbars, lists, tables and boards align. Design tokens all live in `src/styles/tokens.css`.
- **CSS:** `src/styles/index.css` imports every stylesheet in cascade order; new stylesheets must be added there.
- Escape user-provided text with `esc()` from `src/core/utils.js` when interpolating into HTML strings.
