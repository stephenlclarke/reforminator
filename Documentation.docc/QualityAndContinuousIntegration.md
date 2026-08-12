# Quality and Continuous Integration

Generate coverage, run SonarCloud analysis, and publish this documentation.

## Code coverage

`make coverage` runs the Swift tests with instrumentation and writes both `coverage.lcov` for local tooling and `coverage.xml` in SonarQube's generic coverage format. `make coverage-check` applies the repository's current 75% cross-runner line-coverage floor to the unit-testable core.

A clean local Xcode 26.6 run measures 81.35%, while GitHub's macOS 26 runner measures 75.54%; the lower observed value defines the reproducible gate. Coverage includes the model, transformation, suggestion-decoding, protected-content, Codex process, and document-state code. SwiftUI rendering and adapters that require live Apple frameworks, Keychain, imported files, or the OpenAI network are excluded from the percentage but are still compiled in CI. The threshold is below the project's 90% target while those adapters acquire injectable boundaries and deterministic tests; the intended follow-up is to add those tests and raise the floor rather than add percentage-only tests.

## SonarCloud

The `CI and SonarCloud` workflow uploads the generic coverage report to the `stephenlclarke_reforminator` SonarCloud project. Pull requests from forks cannot access the repository token and therefore still run tests and coverage but safely skip the external scan.

For a local authenticated scan:

```bash
export SONAR_TOKEN="..."
make sonar
```

The token remains an environment value and is not written to project files.

## GitHub Pages

The `Documentation` workflow builds this DocC catalog for every pull request and push. A default-branch build packages and retains the static output as a workflow artifact. When the repository is public, it additionally deploys that artifact through GitHub Pages; the current private-repository plan does not support Pages. The workflow derives the hosting base path from the repository name, so links remain correct if the default branch changes.
