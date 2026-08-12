# Assistant Providers and Privacy

Choose a provider according to the document's privacy requirements.

## Local rules

The deterministic local transformer requires no model, account, or network connection. It proposes bounded lexical and sentence-level changes using built-in rules.

## Apple Intelligence

On macOS 26 or later, Reform can use Apple's Foundation Models framework. Supported documents are processed on the Mac and are not sent to an API. Reform checks model availability and language support before enabling the provider.

## Codex session

Codex Assist invokes the installed Codex CLI in an ephemeral, read-only session and uses the CLI's existing ChatGPT sign-in. Reform does not read, copy, or embed Codex credential files. This one-shot process is separate from the currently open Codex task.

## OpenAI API

OpenAI API Assist sends the active document and rewrite preferences to the OpenAI Responses API. The API key is stored in the device-only macOS Keychain with user-presence protection and is not written to repository files or application preferences. macOS asks for approval when Reform uses the key.

Regardless of provider, Reform applies the same protected-content checks before presenting edits.
