# Getting Started

Build, run, and use Reform on a supported Mac.

## Requirements

- macOS 14 or later for the application
- Swift 5.10 or later
- macOS 26 or later and a supported Mac for Apple Intelligence Assist
- Codex CLI with an existing ChatGPT sign-in for Codex Assist
- An OpenAI API key for OpenAI API Assist

## Build and test

Use the repository's reproducible Make targets:

```bash
make build
make test
make coverage-check
```

To build, sign locally, and launch the app:

```bash
./script/build_and_run.sh
```

## Edit a document

Paste text or import a supported document, select a rewrite style and change limit, then request suggestions. Modified passages remain highlighted in the document. A single click cycles through generated alternatives, hovering reveals verb synonyms, and a double-click enables direct editing of that change.

Quoted material, citations, links, identifiers, footnotes, bibliography entries, and reference sections are detected and locked before transformations are applied.
