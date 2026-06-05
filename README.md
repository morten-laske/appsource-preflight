# AppSource Preflight

A GitHub Action that fails your pipeline **before** an AppSource submission by linting `app.json`
against the conventions that otherwise cost you a rejected review hours (or days) later.

> Companion code to the writing at **[mortenlaske.dev](https://mortenlaske.dev)**.

## What it checks

- **`target` is `Cloud`.** The single most common avoidable rejection.
- **No pinned dependency revision.** Every `dependencies[].version` must have a 4th digit of `0`, so a
  partner rebuild of a dependency does not force a version collision on consumers. See
  [Your AppSource dependency is a live product](https://mortenlaske.dev/blog/appsource-core-is-a-live-product/).
- **Required metadata present:** `application`, `platform`, `idRanges`, `name`.

It runs as a single PowerShell step, emits `::error::` annotations on the PR, and exits non-zero on any
problem.

## Usage

```yaml
# .github/workflows/preflight.yml
name: AppSource Preflight
on: [pull_request]
jobs:
  preflight:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      - uses: morten-laske/appsource-preflight@v1
        with:
          app-json-path: app/app.json
```

You can also run it locally:

```powershell
pwsh ./scripts/Test-AppSourceReadiness.ps1 -AppJsonPath app/app.json
```

## Roadmap

This is the cheap, no-compiler gate. The natural next layer is the compile-time one:

- Run **AppSourceCop** as a build step and fail on its warnings (the breaking-change net — see
  [The breaking changes you can't see coming](https://mortenlaske.dev/blog/appsourcecop-breaking-changes-you-cant-see/)).
- Verify each dependency version is actually published before submit.

PRs welcome — especially more pure, no-compiler checks that catch a known AppSource rejection early.

## License

MIT © Morten Laske
