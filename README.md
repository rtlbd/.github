# .github

Default issue forms, pull request templates and labels for repositories in the rtlbd organization.

GitHub uses the templates in this repository for any rtlbd repository that has no templates of its own.
Issue templates and pull request templates are handled separately: a repository with its own pull request
template still gets these issue forms, and the other way round. This only works while this repository is public.

## Issue forms

Blank issues are turned off.

| Form | Title prefix | Labels |
|---|---|---|
| [Bug report](ISSUE_TEMPLATE/1-bug_report.yml) | `[Bug]: ` | `bug` |
| [Feature request](ISSUE_TEMPLATE/2-feature_request.yml) | `[Feature]: ` | `enhancement` |
| [Incident](ISSUE_TEMPLATE/3-incident.yml) | `[Incident]: ` | `incident`, `priority:high` |
| [Task](ISSUE_TEMPLATE/4-task.yml) | `[Task]: ` | `task` |

The number at the start of each file name sets the order in the "New issue" list.
[`config.yml`](ISSUE_TEMPLATE/config.yml) still has a placeholder contact URL.

## Pull request templates

[`pull_request_template.md`](pull_request_template.md) is filled in automatically for every pull request.
The hotfix and release templates are picked with the `template` query parameter on the compare URL:

```text
https://github.com/rtlbd/<repo>/compare/main...<branch>?quick_pull=1&template=hotfix.md
https://github.com/rtlbd/<repo>/compare/main...<branch>?quick_pull=1&template=release.md
```

GitHub documents `PULL_REQUEST_TEMPLATE/` for a repository's own templates. It has not been confirmed
that `?template=` finds the copies in this repository. If it doesn't, copy `PULL_REQUEST_TEMPLATE/` into
the repositories that need it.

## Labels

Issue forms add labels by name, and GitHub skips any label that doesn't exist in the repository.
[`scripts/sync-labels.sh`](scripts/sync-labels.sh) creates the labels from [`labels.yml`](labels.yml)
in every repository. Existing labels get their color and description updated. Nothing is deleted.

```bash
scripts/sync-labels.sh                  # dry run: print the gh commands
scripts/sync-labels.sh --apply          # create or update labels in all repositories
scripts/sync-labels.sh --apply <repo>   # only the named repositories
```

The script lists repositories with `gh repo list` (not archived, not forks, not `.github`), so it needs an
authenticated `gh` even for a dry run. To skip that, pass repository names or `--repos-file <file>`.

To add a label, add it to `labels.yml` with every value in double quotes, then run the script with `--apply`.

## Overriding the defaults

Add your own template to a repository, in its root, `.github/` or `docs/` folder. Any single file in a
repository's own `ISSUE_TEMPLATE/` folder, even just `config.yml`, turns off all of the default issue forms there.

To list repositories that have their own templates:

```bash
gh repo list rtlbd --limit 1000 --no-archived --source --json name --jq '.[].name' |
  while read -r r; do
    f=$(gh api "repos/rtlbd/$r/git/trees/HEAD?recursive=1" --jq '[.tree[].path |
      select(test("^(\\.github/|docs/)?(ISSUE_TEMPLATE/|pull_request_template\\.md$|PULL_REQUEST_TEMPLATE)"; "i"))] | join(" ")')
    [ -n "$f" ] && echo "$r: $f"
  done
```

## Organization profile

[`profile/README.md`](profile/README.md) is shown on https://github.com/rtlbd.

## Privacy

This repository is public. Don't commit private repository names, hostnames or secrets. The issue forms
use free-text service fields for this reason, and `sync-labels.sh` reads the repository list at run time.
`repos.local.txt` is ignored by git if you want a local list for `--repos-file`.
