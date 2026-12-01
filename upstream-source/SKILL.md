---
name: upstream-source
description: Read a dependency's, CLI's, or agent's upstream source at the exact version in use, instead of trusting docs, binary strings, or the moving default branch. Use when verifying behavior, defaults, error paths, or control flow in Codex or another installed tool, or when asked to "read the upstream source" / 读上游源码.
---

# Read Upstream Source

Use this when the answer depends on how an installed tool or library actually
behaves. The goal is a citable answer from the exact version in use, with a
handful of tool calls, not a file-by-file crawl of the default branch.

## 1. Identify the version that is actually running

```bash
command -v <tool>
readlink -f "$(command -v <tool>)"
<tool> --version
```

Also check for a host-embedded copy when relevant: a GUI may run a different
binary from the one on `PATH`.

```bash
ps -o pid,lstart,cmd -C <process-name>
readlink -f /proc/<pid>/exe
```

Then map the version to a tag, and resolve the tag to a commit:

```bash
gh api repos/OWNER/REPO/commits/REF --jq .sha
# or, without gh:
git ls-remote https://github.com/OWNER/REPO.git 'refs/tags/REF^{}'
```

`git ls-remote` without `^{}` returns the annotated tag object, not the commit.
Record `OWNER/REPO`, `REF`, and `COMMIT`. Cite those three; never cite `main`.

## 2. Locate symbols on the default branch, verify at the pinned ref

`gh search code` searches the default branch. Use it only to discover candidate
paths, then confirm the content at `REF`/`COMMIT`. It is rate-limited to about
10 requests per minute, so do not use it as a bulk scanner.

```bash
gh search code 'SYMBOL repo:OWNER/REPO' --limit 20
```

One file at the pinned ref:

```bash
gh api "repos/OWNER/REPO/contents/PATH?ref=REF" \
  -H 'Accept: application/vnd.github.raw'
```

Prefer the raw media type over `--jq .content | base64 -d`: `contents` omits
`content` for files over 1 MB, while the raw endpoint still works.

A file tree at the pinned ref:

```bash
gh api "repos/OWNER/REPO/git/trees/REF?recursive=1" \
  --jq '.tree[] | select(.path|test("PATTERN")) | .path'
```

## 3. Read several files without cloning

GraphQL can fetch multiple blobs in one authenticated request:

```bash
gh api graphql -f query='
query {
  repository(owner:"OWNER", name:"REPO") {
    a: object(expression:"COMMIT:path/one.rs") { ... on Blob { text } }
    b: object(expression:"COMMIT:path/two.rs") { ... on Blob { text } }
  }
}'
```

Use this for a few known files. Switch to a clone when you need `rg`, several
rounds of references, or history.

## 4. Read across files or follow control flow

A blobless sparse clone is the efficient default: one network operation, full
tree metadata, and only the requested files on disk.

```bash
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/upstream"
DIR="$CACHE/OWNER/REPO@COMMIT"
mkdir -p "$(dirname "$DIR")"

if [ ! -d "$DIR/.git" ]; then
  gh repo clone OWNER/REPO "$DIR" -- --filter=blob:none --no-checkout
fi

git -C "$DIR" fetch --depth=1 origin COMMIT
git -C "$DIR" sparse-checkout set --no-cone /path/one /path/two
git -C "$DIR" checkout --detach COMMIT
rg -n 'PATTERN' "$DIR"
```

For a tag where you do not need a pre-existing cache:

```bash
git clone --depth 1 --branch REF --filter=blob:none --sparse \
  https://github.com/OWNER/REPO.git "$DIR"
git -C "$DIR" sparse-checkout set --no-cone /path/one /path/two
git -C "$DIR" rev-parse HEAD
```

Reuse a cache only after checking that it is the right commit:

```bash
test "$(git -C "$DIR" rev-parse HEAD)" = "$COMMIT"
```

## 5. History, when the current state is not enough

```bash
git -C "$DIR" log -S 'SYMBOL' -- path
git -C "$DIR" blame -L START,END path
git -C "$DIR" show COMMIT:path
```

Shallow clones lack the relevant history. Deepen only for the path you need
(`git fetch --deepen=50`), rather than pulling the whole repository.

## 6. Evidence rules

- Cite `owner/repo@commit:path:line`.
- Say whether the evidence is from the exact installed version or from a
  nearby ref. Do not silently substitute `main`.
- Binary strings can establish that a symbol, message, or default exists as a
  string. They cannot establish control flow, which branch sets a value, or the
  absence of a behavior.
- If a Nix package applies patches, inspect the derivation before calling the
  upstream tree authoritative:
  `nix derivation show "$(nix-store -q --deriver "$(readlink -f "$(command -v <tool>)")")"`.
- Prefer source over docs when they disagree, and state the version checked.

## Cost target

- One symbol at a known path: 2-3 calls (resolve commit, fetch raw file, grep).
- One file plus a few references: 3-5 calls, or one sparse clone.
- Cross-file behavior: one clone plus local `rg`, not one request per file.
- Never pipe unauthenticated `curl -s` into `rg`: it turns 403/404 and rate
  limits into empty output that looks like "the code does not exist".
