# Reform

[![Platform: macOS 14+](https://img.shields.io/badge/apple-macOS%2014%2B-lightgrey?logo=apple&logoColor=white)](#run-locally)
[![CI and SonarCloud](https://github.com/stephenlclarke/reforminator/actions/workflows/ci.yml/badge.svg)](https://github.com/stephenlclarke/reforminator/actions/workflows/ci.yml)
[![Documentation](https://github.com/stephenlclarke/reforminator/actions/workflows/docs.yml/badge.svg)](https://github.com/stephenlclarke/reforminator/actions/workflows/docs.yml)
[![Quality Gate Status](https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_reforminator&metric=alert_status)](https://sonarcloud.io/summary/new_code?id=stephenlclarke_reforminator)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=stephenlclarke_reforminator&metric=coverage)](https://sonarcloud.io/summary/new_code?id=stephenlclarke_reforminator)

Reform is a native SwiftUI macOS editor for improving AI-assisted writing.
Paste text or import a document, choose a rewrite style and change limit, then
review every proposed edit in a single interactive document.

It includes:

- on-device verb, clarity, concise, rhythm, and plain-language suggestions
- Apple Intelligence suggestions through Apple's on-device Foundation Models
  framework on supported Macs
- ChatGPT-assisted suggestions through the OpenAI Responses API
- Codex-assisted suggestions through an ephemeral read-only local Codex session
- quality scores for meaning preservation, readability, and grammar
- protected facts, quotations, numbers, URLs, citations, and custom terms
- permanently read-only quotes, citations, URLs, DOIs, footnotes, and
  reference sections
- exact range-based highlights, so repeated words can be edited independently
- click-to-cycle variants, hover alternatives, and double-click editing
- in-session revision history with preview, restore, delete, and clear controls
- a native **About Reform** window with primary research references and a clear
  explanation of how each paper relates to the app

ChatGPT Assist is a writing-quality feature. It is explicitly instructed not to
target AI detectors or watermarks.

## Configure Apple Intelligence Assist

On macOS 26 or later, select **Apple Intelligence** in Reform Settings. Reform
checks whether the Mac is eligible, Apple Intelligence is enabled, the model is
ready, and the current language is supported. Documents are processed in local
batches through Apple's Foundation Models framework, work offline, and are
never sent to an API. Reform's existing protected-content validation still
locks quotations, citations, links, DOIs, footnotes, and reference sections.

The separate **Local rules** button remains available as a deterministic
fallback on every supported macOS version.

## Run locally

```bash
./script/build_and_run.sh
```

The project also includes a Codex Run action in `.codex/environments/environment.toml`.

## Quality and documentation

The repository produces native Swift coverage and SonarQube generic coverage reports. The current gate covers the testable model, transformation, decoding, protection, Codex process, and document-store layers; SwiftUI rendering and external platform or network adapters are excluded from the percentage and remain covered by build and integration checks. A clean local Xcode 26.6 run measures 81.35%, while GitHub's macOS 26 runner measures 75.54%, so the cross-runner gate is 75%. This is below the project's 90% target while the platform adapters acquire injectable boundaries and deterministic tests; the intended follow-up is to add those tests and raise the floor rather than add percentage-only tests.

```bash
make test                 # Run the Swift tests
make coverage             # Write coverage.lcov and coverage.xml
make coverage-check       # Enforce the current 75% cross-runner baseline
make sonar                # Generate coverage and run the authenticated SonarCloud scan
```

`make sonar` reads `SONAR_TOKEN`, falling back to `SONAR_TOKEN_PERSONAL`, without writing either value to disk. The SonarCloud project is [stephenlclarke_reforminator](https://sonarcloud.io/project/overview?id=stephenlclarke_reforminator).

API and product documentation is generated from the `Documentation.docc` catalog on every pull request and push. The static site is retained as a workflow artifact, and the default-branch workflow publishes it to [GitHub Pages](https://stephenlclarke.github.io/reforminator/).

```bash
make docs                 # Generate the static site in _site
make serve-docs           # Generate and preview it at http://localhost:8000
```

## Configure ChatGPT Assist

Open **Reform > Settings**, paste an OpenAI API key, and choose a model. The key
is stored in the device-only macOS Keychain with user-presence protection and is
never included in the repository. macOS asks for approval when Reform uses the
key. Using ChatGPT Assist sends the active document and rewrite preferences to
the OpenAI API; on-device rewriting does not use the network.

## Configure Codex Assist

Install Codex CLI, run `codex login`, and select **Codex session** in Reform
Settings. Reform invokes Codex in ephemeral, read-only mode and uses its existing
ChatGPT sign-in. It does not read, copy, or embed Codex credentials. Codex Assist
uses a separate one-shot session and does not attach to the currently open Codex
task.

## Current import support

Plain text, RTF, HTML, and Word formats are imported using macOS text services
where available. Pages documents should be exported from Pages as RTF or plain
text before import; Pages files are packages and do not expose their writing as
directly readable text.

## Research references

The **Reform > About Reform** window contains the primary sources and explains
their relationship to the product. Its first reference explains that the
Reforminator project name is a playful nod to
[Dr. Heinz Doofenshmirtz's “-inator” inventions](https://www.google.com/url?sa=t&source=web&rct=j&opi=89978449&url=https://phineasandferb.fandom.com/wiki/List_of_Doofenshmirtz%2527s_schemes_and_inventions&ved=2ahUKEwjF9bPA_5uWAxW9a_EDHbB_J8MQFnoECCMQAQ&usg=AOvVaw2Eyz_YbplbiGKD1-PXwI_n).
The quality and review design was informed
by [Watermark under Fire](https://aclanthology.org/2025.findings-emnlp.1148/),
[SIRA](https://proceedings.mlr.press/v267/cheng25c.html),
[Watermark Smoothing Attacks](https://aclanthology.org/2025.findings-emnlp.264/),
[Optimizing Adaptive Attacks](https://proceedings.mlr.press/v267/diaa25a.html),
and [Vaporizer](https://arxiv.org/abs/2605.07481).
[Large Language Model Watermark Stealing With Mixed Integer Programming](https://arxiv.org/abs/2405.19677)
is identified as threat-model background only.

Reform does not implement self-information scoring, detector-guided rewriting,
watermark detection or removal, secret token-list inference, or watermark
stealing. It uses quality-oriented rewriting with visible edits, user-controlled
alternatives, and protected quotations and references.
