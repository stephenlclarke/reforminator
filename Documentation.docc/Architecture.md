# Architecture

Understand how Reform keeps document changes reviewable.

## Application layers

The app follows a compact SwiftUI architecture:

- `Models` defines rewrite changes, revisions, assistant configuration, and research metadata.
- `Services` provides local transformation rules, protected-content detection, suggestion decoding, document import, credential storage, and assistant-provider adapters.
- `Stores` owns the active document, selected alternatives, history, and transformation workflow.
- `Views` renders the resizable editor, review controls, settings, history, and About window.

## Edit lifecycle

Assistant output is decoded into exact source ranges and candidate replacements. Before the store applies a suggestion, it verifies that source text still matches and that the change does not overlap protected content. Accepted changes are represented as alternatives rather than destructive replacements, so the document can render highlights and cycle versions without losing the original text.

Document history is maintained in memory for the current session. A restored revision becomes a new observable state rather than silently replacing the audit trail.
