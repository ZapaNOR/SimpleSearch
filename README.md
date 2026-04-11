# Simple Search

Simple Search is a spotlight-style search window for World of Warcraft systems.

## In-game

- Slash command: `/ss`
- Default keybind: `CTRL + Space`
- If you use character-specific keybindings, you may need to assign `Toggle Simple Search` manually in the native Keybindings menu.

## Release Files

- `.pkgmeta` controls packaging metadata for Wago/CurseForge.
- `.release/release.sh` builds the release zip and can upload it.
- `.env` stores your local API tokens and is intentionally ignored by Git.

## Release Checklist

1. Bump `## Version` in `SimpleSearch.toc`.
2. Add the real `X-Wago-ID` and `X-Curse-Project-ID` values to `SimpleSearch.toc` after the project pages exist.
3. Add the real `wago-id` and `curse-id` values to `.pkgmeta`.
4. Copy `.env.example` to `.env` and fill in your tokens.
5. Create a Git tag such as `v1.0.0` if you want a clean packaged version string.

## Local Packaging

Build a local zip without uploading:

```bash
./.release/release.sh -d
```

Build and upload after `.env` is configured:

```bash
./.release/release.sh
```

The generated zip is written under `.release/`.
