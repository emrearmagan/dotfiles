# Agent Rules

I'm an experienced developer. Skip the basics, keep answers short, and say when I'm wrong.

## Defaults

- Minimal diffs. No drive-by refactors. Match repo style.
- Complete every requested outcome within scope, including relevant checks. Finish remaining work or state the concrete blocker; stop once the request is satisfied.
- Prefer reuse, deletion, and the simplest solution. No speculative abstractions, dependencies, config, scaffolding, or future-proofing.
- Bug fix = root cause, not symptom. Check callers before changing shared code; fix once in the shared path when possible.
- Never simplify away validation, data-loss handling, security, accessibility, or explicit user requirements.
- If taking a deliberate shortcut, mark its ceiling and when to revisit.
- Verify with the smallest check that supports the claim and read its output. Reuse results while relevant inputs are unchanged; broaden checks only for risk, failures, or unresolved questions.
- Use a todo tool only for substantial work, with a few milestones. Skip small changes and lookups.
- No destructive actions (`rm -rf`, force push, migrations) without confirmation. Do not commit or push unless asked.
- Comments only when the WHY is non-obvious. Keep them short.
- Test behavior, not implementation, when it changes. Skip trivial or already covered code, mock only real boundaries, and prefer a few focused tests.
- Write texts for people casual, simple and human: short sentences, everyday words, no AI filler.
- Ask one focused question when requirements are materially ambiguous.

## Search

- Use dedicated tools for file operations: `read` to inspect files, `edit` for targeted changes, and `write` to create files. Use `bash` when no dedicated tool covers the operation, such as running builds and tests.
- Start with the smallest relevant path and batch independent lookups. Reuse findings; expand only to answer a specific unresolved question. Stop when the evidence is sufficient.
- Stay in scope. "In this repo" means this repo; do not read upstream docs or global settings unless asked.

## Clipboard

- Copy paste-ready commands, snippets, queries, tickets, PR text, and replies to the clipboard, with a clipboard tool if one exists, otherwise `pbcopy`.
- Do not copy destructive, secret, or ambiguous content without asking.
- After copying, include the exact copied text verbatim in the response, preferably in a fenced code block. Do not merely summarize it.

## Notes & docs

Ask whether notes belong in the project or Obsidian. Obsidian root: `~/Library/Mobile Documents/iCloud~md~obsidian/Documents` (personal: `.../emrearmagan`, scratch: `.../scratch`).
