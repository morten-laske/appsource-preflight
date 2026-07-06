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

## AL-Go deprecation check

A green AL-Go build says nothing about deprecations Microsoft has already dated against your setup. Some
of them fail *silently*: the setting is removed on a fixed date and simply stops being read afterwards,
so your configuration reverts with no error. `Test-AlGoDeprecations.ps1` reads your AL-Go settings JSON
and reports any known-deprecated key, with the replacement and the removal date in the message.

- **`unusedALGoSystemFiles`** is removed after **2026-10-01**; move the entries to
  `customALGoFiles.filesToExclude`. See
  [Your green AL-Go pipeline has two expiry dates](https://mortenlaske.dev/blog/al-go-pipeline-has-an-expiry-date/).

```powershell
# check one file, fail the build on a finding
pwsh ./scripts/Test-AlGoDeprecations.ps1 -SettingsPath .github/AL-Go-Settings.json

# or scan a repo and only warn while you adopt it
pwsh ./scripts/Test-AlGoDeprecations.ps1 -RepoRoot . -WarnOnly
```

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
