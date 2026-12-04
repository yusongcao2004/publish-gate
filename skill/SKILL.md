---
name: publish-gate
description: Turn private local work into clean public GitHub repositories without leaking anything. Use when the owner asks to "put my projects on GitHub", "publish as much as I can", "open-source this folder", "which of my work could be public", or wants a batch of small tools, skills or old experiments tidied and released. Covers the inventory of past work (including assistant session logs), candidate cards, a per-repository yes/no from the owner, working on copies only, an independent pre-release review, a scan for private data, and a dry-run-first publish with a neutral commit identity.
---

# publish-gate

The job is to move work from "it runs on my machine" to "a stranger can clone it and nothing private came along". The owner decides what goes out. Everything else is preparation that can be done without asking.

Two commands ship with this skill and must be on PATH:

- `publish-scan FOLDER` reports private data and loose ends. Exit 1 means do not publish.
- `publish-repo FOLDER --owner NAME` runs the scan, shows the file list, and stops. It creates the repository only with `--yes`.

## Rules that do not bend

1. Work on copies. The originals are never edited, moved or deleted.
2. Nothing is created on GitHub until the owner has said yes to that repository by name. A general "publish as much as possible" is permission to prepare, not to publish.
3. The only copyright holder is the owner, written the way the owner chose. No assistant is named as author anywhere: not in the licence, the README, the commit author, or a trailer line.
4. These never go out: client work, other people's code or data, coursework and exam material, real messages, real financial figures, anything a third party would recognise as theirs.
5. A failed scan is not argued with. Fix the file or leave the repository unpublished.
6. Private notes written for the owner stay local. Keep them out with `--keep-out`, not with `.gitignore`, so their names are not published either.

## Stages

### 1. Inventory

List what exists before judging it: tool folders, skills, scripts on PATH, old experiments, and assistant session logs. Logs are large; digest them first (user messages and final answers, redacted, split into parts of a size a model can read in one go) and have each part read into candidate cards. A card has: a working name, one sentence on what it does, where the source lives, which class it is, and what blocks it.

Two classes are enough:

- Class 1, mature: it already works and is used. It only needs tidying.
- Class 2, salvage: a normal task from a conversation whose result can be rebuilt into a small tool or template with synthetic examples.

Merge the cards into one list and mark what should not be published and why.

### 2. Ask the owner, one repository at a time

Do not show a table and ask "which ones". Ask one yes/no question per repository, each with a plain sentence that says what the thing is to someone who has forgotten it, and your recommendation. Record the answers. Settle the copyright line in the same sitting.

### 3. Prepare a local copy

For each yes: copy the public files into a new folder, remove what is personal (names, paths, hosts, wording that only makes sense for the owner), add a README, a licence, a `.gitignore` and an offline test. Write a private note for the owner next to it: what was removed, what was added, what was verified with the exact command and result, what was not verified, and an honest opinion of how useful the thing is.

Class 2 repositories are written fresh. Their examples are invented and the README says so.

### 4. Independent review

A second pass by a fresh session, with the instructions in `templates/review-prompt.txt`. Its job is to find real defects and fix them with a test for each, make the README true, and re-check the sanitising. It writes a short record of what it changed. If the owner has said changes need no approval, apply them; report them afterwards.

Then verify the review yourself: run the tests in the documented environment, read the diff against the pre-review copy, and do not accept a change you cannot explain.

### 5. Scan

```
publish-scan FOLDER --deny deny.txt --exclude NOTE.md
```

`deny.txt` holds the owner's own private words, one per line: real names, usernames, domains, client names, street names. It lives outside every repository. The built-in rules cover keys and tokens, e-mail addresses, home paths, attribution lines and leftover placeholders, and they also look at printable text inside binary files.

### 6. Publish

```
publish-repo FOLDER --owner NAME --desc "..." --keep-out NOTE.md
```

Read the dry-run file list. Then repeat with `--yes` and with `PUBLISH_GATE_NAME` and `PUBLISH_GATE_EMAIL` set to the identity the owner wants on the commit (a provider "noreply" address keeps the real one private). Afterwards open the repository page once and check the file list and the rendered README.

### 7. Report

One short message: what was published with links, what was changed during review, what was held back and why. No list of things the owner did not ask about.

## Things that went wrong before

- An unattended reviewer stopped to ask for confirmation because of a standing "align before multi-file changes" rule. Say in the prompt that the run is unattended and agreed.
- "Stop if it depends on a secret" was read too broadly. Say "stop only if it cannot run at all without the owner's own secret".
- A key pattern such as `sk-` followed by a few characters matches ordinary words like "task-notification". Require a boundary before it and a realistic length.
- Fixtures with realistic fake tokens get a push rejected by the host's secret scanning. Build such fixtures at test time instead of committing them.
- Creating ten repositories within a few minutes hit the host's creation limit and the rest were refused. Space them out, and continue the refused ones later with `--resume` instead of starting over.
- A test compared a temporary path before and after symlinks were resolved. It passed in the reviewer's sandbox and failed in a normal terminal. Re-run every test yourself in an ordinary shell after a review.
- Tests passed only under one interpreter because of optional libraries. Write the needed environment into the README, not just the private note.
