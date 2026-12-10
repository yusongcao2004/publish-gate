# publish-gate

English · [简体中文](README.zh-CN.md) · [Deutsch](README.de.md)

I keep a lot of small tools and experiments on my own machine. Putting them on GitHub is easy; putting them there without a home path, an e-mail address or a half-finished licence line is the part I kept getting wrong. This repository is the checklist I ended up with, written as a skill for a coding assistant, plus the two commands that enforce it.

## What is in here

- `bin/publish-scan` checks a folder for things that should not go public and exits 1 if it finds any.
- `bin/publish-repo` publishes one prepared folder as a new repository. It is a dry run unless you pass `--yes`.
- `skill/SKILL.md` is the whole procedure: inventory, one yes/no per repository from the owner, work on copies, an independent review, the scan, the publish, the report.
- `templates/` has the review instructions I give to a second session, the private note I write for myself next to each repository, and an example deny list.

## Requirements

Python 3.9 or newer for the scanner, with no extra packages. Bash, `git` 2.28 or newer and the GitHub CLI `gh` (already logged in) for publishing. I use it on macOS. Linux should work; I have not tried it.

## Install

```
git clone https://github.com/yusongcao2004/publish-gate.git
cd publish-gate
export PATH="$PWD/bin:$PATH"
```

To use the procedure as a skill, copy `skill/SKILL.md` into the skills folder of your assistant.

## Scan

```
publish-scan path/to/folder
publish-scan path/to/folder --deny deny.txt --exclude NOTE.md
```

Blocking findings: private keys, API keys and tokens in the common formats, JSON web tokens, quoted secrets assigned to names such as `password` or `api_key` (values that are plainly placeholders, such as ones containing "example" or "fixture", are let through), e-mail addresses, home paths, commit attribution trailers, leftover placeholders in the licence, anything on your deny list, and a missing README. Warnings: IP addresses, large files, symlinks, non-ASCII file names, a missing licence. `--strict` makes warnings block too.

The deny list is a plain text file with one private word per line, such as your real name, a client, a domain. Matching ignores case and also looks at file names. Keep that file outside every repository. `templates/deny.example.txt` shows the format.

Binary files are not skipped. The scanner pulls the printable text out of them, which catches an address left in audio or image metadata.

Addresses at `example.com`, provider "noreply" addresses, home paths such as `/Users/you/`, and the reserved documentation IP ranges are accepted. Secrets are masked in the report.

Exit status: 0 nothing blocking, 1 blocking findings, 2 usage error.

## Publish

```
publish-repo path/to/folder --owner your-account --desc "One line" --keep-out NOTE.md
```

This runs the scan, prints the files that would be committed, and stops. Nothing is created.

```
export PUBLISH_GATE_NAME="your-account"
export PUBLISH_GATE_EMAIL="12345+your-account@users.noreply.github.com"
publish-repo path/to/folder --owner your-account --desc "One line" --keep-out NOTE.md --yes
```

With `--yes` it makes the first commit on `main` with exactly that identity (the global git identity is never used), creates the repository with `gh`, and pushes using the account `gh` is logged in as. Files named with `--keep-out` stay on disk and are excluded through `.git/info/exclude`, so their names do not appear in a published `.gitignore`. Repositories are public unless you pass `--private`.

If creating the repository or pushing fails, for example because the host says you are creating repositories too quickly, the local commit is kept. Run the same command again later with `--resume` added and it continues from that commit.

It refuses to run when the scan blocks, when the folder already has a `.git`, when the repository already exists, or when the commit message carries an attribution line.

## Tests

```
bash tests/run.sh
```

The tests are offline. They build their fixtures at run time, use a stand-in for `gh`, and make commits only inside a temporary directory.

## Limits

The scanner works on patterns. It will not notice a private fact written in ordinary words, a screenshot of a chat, or a client's logo. That is what the deny list and reading the files yourself are for. It only looks at the files in the folder, not at git history, so use it before the first commit. `publish-repo` only makes first commits; it is not a release tool.

## Licence

MIT.
