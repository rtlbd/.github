#!/usr/bin/env bash
# Create/update the labels from labels.yml in every repository.
#
# Issue forms reference labels by name, and GitHub silently skips labels that
# don't exist in the target repo, so every repo needs them.
#
# Usage:
#   scripts/sync-labels.sh                  # dry run (default): print the gh commands only
#   scripts/sync-labels.sh --apply          # actually create/update labels
#   scripts/sync-labels.sh --apply repo1 repo2  # only the named repos
#
# Repos are discovered at runtime with `gh repo list` (non-archived, non-fork,
# excluding .github). No repo names are stored in this public repo.
#
# Options:
#   --dry-run       Print commands without running them (default).
#   --apply         Run the commands. Requires an authenticated `gh`.
#   --owner NAME    GitHub owner (default: rtlbd).
#   --repos-file F  Read repo names from F (one per line) instead of `gh repo list`.
#                   Keep such a file outside this repo, or name it repos.local.txt (gitignored).
#   -h, --help      Show this help.
#
# `gh label create --force` updates the color/description of labels that
# already exist, so the script is safe to re-run. It never deletes labels.

set -euo pipefail

OWNER="rtlbd"
DRY_RUN=1
SELECTED=()
REPOS_FILE=""

usage() { sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --apply)   DRY_RUN=0 ;;
    --owner)   OWNER="${2:?--owner needs a value}"; shift ;;
    --repos-file) REPOS_FILE="${2:?--repos-file needs a value}"; shift ;;
    -h|--help) usage; exit 0 ;;
    -*)        echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    *)         SELECTED+=("$1") ;;
  esac
  shift
done

# Repo list is never stored in this (public) repo, so private repo names stay private.
# Priority: names on the command line > --repos-file > live list from `gh`.
if [[ ${#SELECTED[@]} -gt 0 ]]; then
  REPOS=("${SELECTED[@]}")
elif [[ -n "$REPOS_FILE" ]]; then
  [[ -f "$REPOS_FILE" ]] || { echo "Repos file not found: $REPOS_FILE" >&2; exit 1; }
  mapfile -t REPOS < <(sed -e 's/#.*//' -e 's/[[:space:]]//g' "$REPOS_FILE" | grep -v '^$')
else
  command -v gh >/dev/null || { echo "gh CLI not found (or pass repo names / --repos-file)" >&2; exit 1; }
  # All repos of OWNER that are not archived and not forks, excluding .github itself.
  mapfile -t REPOS < <(gh repo list "$OWNER" --limit 1000 --no-archived --source \
    --json name --jq '.[].name' | grep -vx '\.github' | sort -f)
fi
[[ ${#REPOS[@]} -gt 0 ]] || { echo "No repositories to sync" >&2; exit 1; }

LABELS_FILE="$(cd "$(dirname "$0")/.." && pwd)/labels.yml"
[[ -f "$LABELS_FILE" ]] || { echo "labels.yml not found at $LABELS_FILE" >&2; exit 1; }

# Parse labels.yml (flat list, double-quoted values) into TSV: name<TAB>color<TAB>description
mapfile -t LABELS < <(awk '
  function val(s) { sub(/^[^:]*:[ \t]*"/, "", s); sub(/"[ \t]*$/, "", s); return s }
  /^- name:/          { if (name != "") print name "\t" color "\t" desc; name = val($0); color = ""; desc = "" }
  /^[ \t]+color:/       { color = val($0) }
  /^[ \t]+description:/ { desc = val($0) }
  END                 { if (name != "") print name "\t" color "\t" desc }
' "$LABELS_FILE")

[[ ${#LABELS[@]} -gt 0 ]] || { echo "No labels parsed from $LABELS_FILE" >&2; exit 1; }

for line in "${LABELS[@]}"; do
  IFS=$'\t' read -r _n c _d <<<"$line"
  [[ "$c" =~ ^[0-9a-fA-F]{6}$ ]] || { echo "Bad color '$c' in: $line" >&2; exit 1; }
done

if [[ $DRY_RUN -eq 1 ]]; then
  echo "# Dry run: nothing is changed. Re-run with --apply to execute."
else
  command -v gh >/dev/null || { echo "gh CLI not found" >&2; exit 1; }
  gh auth status >/dev/null 2>&1 || { echo "gh is not authenticated (run: gh auth login)" >&2; exit 1; }
fi
echo "# ${#LABELS[@]} labels x ${#REPOS[@]} repos (owner: $OWNER)"

failed=()
for repo in "${REPOS[@]}"; do
  echo "## $OWNER/$repo"
  for line in "${LABELS[@]}"; do
    IFS=$'\t' read -r name color desc <<<"$line"
    cmd=(gh label create "$name" --color "$color" --description "$desc" --force --repo "$OWNER/$repo")
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '%q ' "${cmd[@]}"; echo
    elif ! "${cmd[@]}"; then
      failed+=("$OWNER/$repo:$name")
    fi
  done
done

if [[ ${#failed[@]} -gt 0 ]]; then
  echo "Failed (${#failed[@]}):" >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
