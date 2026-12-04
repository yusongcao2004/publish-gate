#!/bin/bash
# Offline tests. Fixtures are built here at run time so that no realistic-looking
# secret is ever committed to the repository.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
scan="$root/bin/publish-scan"
pub="$root/bin/publish-repo"
tmp="$(mktemp -d)"
trap 'rm -r "$tmp"' EXIT
pass=0; fail=0
ok() { pass=$((pass+1)); echo "ok   $1"; }
no() { fail=$((fail+1)); echo "FAIL $1"; }
expect() { # name, wanted status, wanted text ("" = any), command...
  local name="$1" want="$2" text="$3"; shift 3
  local out; out="$("$@" 2>&1)"; local rc=$?
  if [ "$rc" -ne "$want" ]; then no "$name (status $rc, wanted $want)"; echo "$out" | sed 's/^/     /'; return; fi
  if [ -n "$text" ] && ! printf '%s' "$out" | grep -Fq -- "$text"; then no "$name (missing: $text)"; echo "$out" | sed 's/^/     /'; return; fi
  ok "$name"
}
fresh() { local d="$tmp/$1"; mkdir -p "$d"; echo "# demo" > "$d/README.md"; echo "MIT" > "$d/LICENSE"; echo "$d"; }
rep() { printf "%${2}s" "" | tr ' ' "$1"; }

d="$(fresh clean)"; echo 'print("hello")' > "$d/a.py"
expect "clean folder passes" 0 "0 blocking" "$scan" "$d"

d="$(fresh mail)"; echo "write to someone@""corp-mail.io" > "$d/a.txt"
expect "e-mail address blocks" 1 "email" "$scan" "$d"

d="$(fresh safe)"
{ echo "mail jane@example.com or 12345+jane@users.noreply.github.com"; echo "cd /Users/you/project"; echo "a task-notification arrived"; echo "listen on 127.0.0.1 and 192.0.2.7"; echo "icon@2x.png"; } > "$d/a.txt"
expect "placeholders and ordinary words pass" 0 "0 blocking, 0 warnings" "$scan" "$d"

d="$(fresh home)"; echo "open /Users/""realperson/notes.txt" > "$d/a.txt"
expect "home path blocks" 1 "home-path" "$scan" "$d"

d="$(fresh key)"; echo "key = sk-$(rep a 30)" > "$d/a.txt"
expect "api key blocks" 1 "api-key" "$scan" "$d"
if "$scan" "$d" | grep -q "$(rep a 30)"; then no "key is masked in the report"; else ok "key is masked in the report"; fi

d="$(fresh ghtok)"; echo "token gh""p_$(rep B 36)" > "$d/a.txt"
expect "github token blocks" 1 "github-token" "$scan" "$d"

d="$(fresh aws)"; echo "id AKIA$(rep Q 16)" > "$d/a.txt"
expect "aws key blocks" 1 "aws-key" "$scan" "$d"

d="$(fresh pem)"; echo "-----BEGIN RSA PRIVATE"" KEY-----" > "$d/a.pem"
expect "private key blocks" 1 "private-key" "$scan" "$d"

d="$(fresh jwt)"; echo "eyJ$(rep a 12).eyJ$(rep b 12).$(rep c 8)" > "$d/a.txt"
expect "jwt blocks" 1 "jwt" "$scan" "$d"

d="$(fresh assign)"; echo "password = \"$(rep k 14)\"" > "$d/a.cfg"
expect "secret assignment blocks" 1 "secret-assignment" "$scan" "$d"
d="$(fresh assign2)"; echo 'password = "$PASSWORD_FROM_ENV"' > "$d/a.cfg"
expect "assignment from a variable passes" 0 "" "$scan" "$d"
d="$(fresh assign3)"; echo 'secret = "fixture-secret-marker"' > "$d/a.py"
expect "obvious placeholder value passes" 0 "" "$scan" "$d"
d="$(fresh nested)"; echo 'log="$tmp/home/logs"; other=${base}/Users/list' > "$d/a.sh"
expect "home-looking folder inside a longer path passes" 0 "0 blocking" "$scan" "$d"

d="$(fresh trailer)"; echo "Co-Authored""-By: Some Bot" > "$d/NOTES"
expect "attribution trailer blocks" 1 "ai-attribution" "$scan" "$d"

d="$(fresh holder)"; echo "Copyright (c) 2026 COPYRIGHT""_HOLDER" > "$d/LICENSE"
expect "leftover placeholder blocks" 1 "placeholder" "$scan" "$d"

d="$(fresh deny)"; echo "thanks to Wanda Private for the idea" > "$d/a.txt"; printf '# words\nwanda private\n' > "$tmp/deny.txt"
expect "deny list blocks, ignoring case" 1 "deny-list" "$scan" "$d" --deny "$tmp/deny.txt"
expect "same folder passes without the list" 0 "" "$scan" "$d"
d="$(fresh denyname)"; echo x > "$d/wanda private.txt"
expect "deny list also checks file names" 1 "in file name" "$scan" "$d" --deny "$tmp/deny.txt"
expect "unreadable deny list is a usage error" 2 "cannot read" "$scan" "$d" --deny "$tmp/none.txt"

d="$(fresh bin)"; printf 'RIFF\0\0\0\0WAVE artist=who@%s\0\0' studio-mail.io > "$d/a.wav"
expect "text inside a binary file is checked" 1 "email" "$scan" "$d"

d="$(fresh excl)"; echo "open /Users/""realperson/x" > "$d/NOTE.md"
expect "excluded file is skipped" 0 "" "$scan" "$d" --exclude NOTE.md

d="$tmp/noreadme"; mkdir -p "$d"; echo x > "$d/a.txt"
expect "missing README blocks" 1 "README" "$scan" "$d"

d="$(fresh warn)"; echo "server 8.8.""4.4" > "$d/a.txt"
expect "ip address only warns" 0 "ip-address" "$scan" "$d"
expect "strict turns warnings into failures" 1 "ip-address" "$scan" "$d" --strict
d="$(fresh ver)"; echo "version 999.1.2.3" > "$d/a.txt"
expect "impossible ip is ignored" 0 "0 warnings" "$scan" "$d"

d="$(fresh space dir)"; mkdir -p "$tmp/with space"; d="$(fresh "with space/repo")"; echo ok > "$d/my file.txt"
expect "spaces in paths" 0 "0 blocking" "$scan" "$d"
expect "not a folder is a usage error" 2 "not a folder" "$scan" "$tmp/nope"

expect "the repository passes its own scan" 0 "0 blocking" "$scan" "$root"

# publish-repo, with a stand-in for gh
stub="$tmp/stub"; mkdir -p "$stub"
cat > "$stub/gh" <<'STUB'
#!/bin/bash
echo "$*" >> "$GH_LOG"
[ "$1 $2" = "repo view" ] && exit "${GH_VIEW_RC:-1}"
if [ "$1 $2" = "repo create" ]; then
  bare="$GH_REMOTES/$(basename "$3").git"
  git init -q --bare -b main "$bare" && git remote add origin "$bare" || exit 1
fi
exit 0
STUB
chmod +x "$stub/gh"
export GH_LOG="$tmp/gh.log" GH_REMOTES="$tmp/remotes"; : > "$GH_LOG"; mkdir -p "$GH_REMOTES"
run_pub() { PATH="$stub:$PATH" "$pub" "$@"; }

d="$(fresh pub1)"; echo "private" > "$d/NOTE.md"; echo 'echo hi' > "$d/run.sh"
expect "dry run stops before creating anything" 0 "dry run" run_pub "$d" --owner someone --keep-out NOTE.md
[ ! -e "$d/.git" ] && [ ! -s "$GH_LOG" ] && ok "dry run left no .git and did not call gh" || no "dry run left no .git and did not call gh"
expect "dry run marks kept-out files" 0 "(kept out) NOTE.md" run_pub "$d" --owner someone --keep-out NOTE.md
expect "owner is required" 2 "--owner is required" run_pub "$d"
expect "bad repository name is refused" 2 "repository name" run_pub "$d" --owner someone --name "bad name"
expect "attribution in the message is refused" 2 "attribution" run_pub "$d" --owner someone --message "x Co-Authored""-By: y"
expect "identity is required with --yes" 2 "PUBLISH_GATE_NAME" env -u PUBLISH_GATE_NAME -u PUBLISH_GATE_EMAIL PATH="$stub:$PATH" "$pub" "$d" --owner someone --yes
[ ! -e "$d/.git" ] && ok "no .git after a refused publish" || no "no .git after a refused publish"

export PUBLISH_GATE_NAME="tester" PUBLISH_GATE_EMAIL="tester@example.com"
expect "publish with --yes" 0 "published: https://github.com/someone/pub1" run_pub "$d" --owner someone --desc "a demo" --keep-out NOTE.md --yes
files="$(git -C "$d" ls-files | tr '\n' ' ')"
[ "$files" = "LICENSE README.md run.sh " ] && ok "kept-out file is not committed" || no "kept-out file is not committed ($files)"
who="$(git -C "$d" log -1 --format='%an <%ae> | %cn <%ce>')"
[ "$who" = "tester <tester@example.com> | tester <tester@example.com>" ] && ok "commit uses the given identity" || no "commit uses the given identity ($who)"
grep -Fq "repo create someone/pub1 --public --source . --remote origin --description a demo" "$GH_LOG" && ok "gh is asked for the right repository" || { no "gh is asked for the right repository"; cat "$GH_LOG"; }
pushed="$(git --git-dir "$GH_REMOTES/pub1.git" ls-tree -r --name-only main | tr '\n' ' ')"
[ "$pushed" = "LICENSE README.md run.sh " ] && ok "the remote received exactly the public files" || no "the remote received exactly the public files ($pushed)"
[ -e "$d/NOTE.md" ] && ok "kept-out file still exists locally" || no "kept-out file still exists locally"
expect "second run is refused" 2 "already has a .git" run_pub "$d" --owner someone --yes

d="$(fresh pub2)"; echo "open /Users/""realperson/x" > "$d/a.txt"
expect "blocked scan stops the publish" 1 "nothing was created" run_pub "$d" --owner someone --yes
[ ! -e "$d/.git" ] && ok "no .git after a blocked scan" || no "no .git after a blocked scan"

d="$(fresh pub3)"
expect "existing repository is refused" 2 "already exists" env GH_VIEW_RC=0 PATH="$stub:$PATH" "$pub" "$d" --owner someone --yes
d="$(fresh pub4)"
expect "private flag is passed on" 0 "" run_pub "$d" --owner someone --private --yes
grep -Fq "repo create someone/pub4 --private" "$GH_LOG" && ok "private repository requested" || no "private repository requested"

# a create that fails (as when the host says "too many repositories"), then --resume
d="$(fresh pub5)"; echo "private" > "$d/NOTE.md"
cat > "$stub/gh-failing" <<'STUB'
#!/bin/bash
[ "$1 $2" = "repo view" ] && exit 1
exit 1
STUB
chmod +x "$stub/gh-failing"; mkdir -p "$tmp/failbin"; cp "$stub/gh-failing" "$tmp/failbin/gh"
expect "failed create keeps the local commit" 2 "retry later with --resume" env PATH="$tmp/failbin:$PATH" "$pub" "$d" --owner someone --keep-out NOTE.md --yes
expect "plain rerun is refused" 2 "use --resume" run_pub "$d" --owner someone --keep-out NOTE.md --yes
expect "resume finishes the publish" 0 "published: https://github.com/someone/pub5" run_pub "$d" --owner someone --keep-out NOTE.md --yes --resume
[ "$(git -C "$d" rev-list --count HEAD)" = "1" ] && ok "resume made no second commit" || no "resume made no second commit"
pushed="$(git --git-dir "$GH_REMOTES/pub5.git" ls-tree -r --name-only main | tr '\n' ' ')"
[ "$pushed" = "LICENSE README.md " ] && ok "resume pushed only the public files" || no "resume pushed only the public files ($pushed)"
d="$(fresh pub6)"
expect "resume without a commit is refused" 2 "no .git to continue" run_pub "$d" --owner someone --yes --resume
d="$(fresh pub7)"
expect "setup for changed-files case" 2 "" env PATH="$tmp/failbin:$PATH" "$pub" "$d" --owner someone --yes
echo "later edit" >> "$d/README.md"
expect "resume refuses when files changed after the commit" 2 "files changed" run_pub "$d" --owner someone --yes --resume

echo "passed $pass, failed $fail"
[ "$fail" -eq 0 ]
