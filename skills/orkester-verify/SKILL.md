---
name: orkester-verify
description: Verification-setup step of the orkester pipeline. Use when a repo has no verification harness or feature map, or when a plan touches a surface the harness does not cover. Detects the stack, picks the best automation per surface (Playwright for web, Maestro/XCUITest/Espresso for mobile, pexpect for CLI, plain tests for libraries), generates the harness, and writes the feature map.
---

# orkester-verify

Make the repo verifiable: every user-facing surface gets an automation harness, and the feature map tells any agent how to reach each feature and what proves it works. Verification against the real running app comes first; deterministic unit tests come last.

## Procedure

1. **Detect the surfaces.** Read manifests and the tree: `package.json` + a web framework → web; `ios/`/`android/`/`pubspec.yaml`/React Native → mobile; a `main` with flags or a `cmd/` dir → CLI; routes without a frontend → API; Electron/Tauri → desktop; none of these → library.
2. **Pick the harness per surface** (table below). Prefer what the repo already has — extend an existing Playwright setup; never install a second harness for the same surface.
3. **Generate the harness**: config, one smoke test per surface that boots the real app and reaches its main screen, and a make/npm target per surface (`verify-web`, `verify-mobile`, `verify-cli`) plus `verify-all`. The smoke test must pass before you finish this step.
4. **Write `.orkester/feature-map.md`, filled from the project — never a stub.** Extract the features from the code itself, per surface:
   - Web: enumerate the router (route files, page components, navigation) — one entry per reachable page or flow.
   - Mobile: enumerate the navigation graph (navigators, storyboards, route tables) — one entry per screen flow.
   - CLI: enumerate the commands and flags (`cmd/` tree, argument parser registrations) — one entry per command.
   - API: enumerate the endpoints (route registrations, OpenAPI spec if present) — one entry per endpoint group.
   Each entry gets: the feature's name, how to reach it (the route, command, or screen path — taken from the code, with a `path:line` reference), and what proves it works (the observable fact). STE sentences. When init already onboarded the repo, start from the findings in `.orkester/project.md` instead of re-sweeping. When you cannot tell what a route or command does from the code, write the entry with what you know and mark it `[confirm]` — list the `[confirm]` entries for the user at the end rather than inventing behavior. Plans add entries for what they build, in the same task that builds it.
5. **Record the choices** at the top of the feature map: surface → harness → verify command, so orkester-plan can write real `Verify:` lines.

## Harness choices

| Surface | First choice | Fallbacks / notes |
|---|---|---|
| Web | Playwright | Reuse existing Cypress if present. Headed run available for debugging. |
| Mobile (RN/Flutter/native) | Maestro (cross-platform flows) | XCUITest for iOS-only, Espresso for Android-only. Simulator/emulator must boot in CI too. |
| CLI / TUI | pexpect or `expect` scripts; golden-file output tests | For TUIs, drive the pty and assert on screen text. |
| API / backend | Integration tests against a running instance + real DB (testcontainers or a throwaway local DB) | Contract tests when there are external consumers. |
| Desktop (Electron/Tauri) | Playwright (Electron driver) / WebDriver | |
| Library | The stack's unit test runner only | No E2E layer; the "running app" is the test suite. |

## Rules

- The harness must run the real application — real build, real DB where feasible. A mocked boundary is a last resort and gets a comment naming why.
- Smoke first, depth later: this step ships booting harnesses and the map, not full coverage. Coverage grows task by task via each task's `Verify:`.
- Keep the feature map current: a plan task that changes a flow updates its entry in the same task.
