# Issue tracker: GitHub

Issues and specs for this repo live as GitHub issues on `qhamza/cassetto`.

**Use `gh api` (REST) for all operations.** `gh issue`, `gh label` and `gh pr` go through GraphQL, which Claude Code cloud sessions refuse with HTTP 403.

## Conventions

- **Create an issue**: `gh api repos/qhamza/cassetto/issues -f title='...' -F body=@body.md -f 'labels[]=ready-for-agent'`. Write the body to a file outside the repo first.
- **Read an issue**: `gh api repos/qhamza/cassetto/issues/<n>` and `gh api repos/qhamza/cassetto/issues/<n>/comments`.
- **List issues**: `gh api --paginate 'repos/qhamza/cassetto/issues?state=open&per_page=100' --jq '.[] | select(.pull_request | not) | {number, title, labels: [.labels[].name]}'`. Add `&labels=<name>` to filter.
- **Edit the body**: `gh api -X PATCH repos/qhamza/cassetto/issues/<n> -F body=@body.md`
- **Comment**: `gh api repos/qhamza/cassetto/issues/<n>/comments -F body=@comment.md`
- **Apply a label**: `gh api repos/qhamza/cassetto/issues/<n>/labels -f 'labels[]=<name>'`
- **Remove a label**: `gh api -X DELETE repos/qhamza/cassetto/issues/<n>/labels/<name>`
- **Close**: comment first, then `gh api -X PATCH repos/qhamza/cassetto/issues/<n> -f state=closed`

Never put real bills, documents or personal data in an issue.

## Blocking

Use GitHub's native issue dependencies:

- **Add an edge**: `gh api repos/qhamza/cassetto/issues/<child>/dependencies/blocked_by -F issue_id=<blocker-id>`, where `<blocker-id>` is the blocker's numeric database id (`gh api repos/qhamza/cassetto/issues/<n> --jq .id`), not its `#number`.
- **Read the blockers**: `gh api repos/qhamza/cassetto/issues/<n>/dependencies/blocked_by --jq '.[] | {number, state}'`

If dependencies aren't available, put a `Blocked by: #<n>, #<n>` line at the top of the child body. A ticket is unblocked when every blocker is closed.

## Pull requests as a triage surface

**PRs as a request surface: no.** _(Set to `yes` if this repo treats external PRs as feature requests; `/triage` reads this flag.)_

## When a skill says "publish to the issue tracker"

Create a GitHub issue.

## When a skill says "fetch the relevant ticket"

Read the issue and its comments, as above.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a single issue with **child** issues as tickets.

- **Map**: a single issue labelled `wayfinder:map`, holding the Notes / Decisions-so-far / Fog body.
- **Child ticket**: a GitHub sub-issue of the map: `gh api repos/qhamza/cassetto/issues/<map>/sub_issues -F sub_issue_id=<child-id>` (database id). If unavailable, use a task list in the map body and `Part of #<map>` at the top of the child body. Labels: `wayfinder:<type>` (`research`/`prototype`/`grilling`/`task`).
- **Blocking**: as above.
- **Frontier query**: the map's open children with no open blocker and no assignee; first in map order wins.
- **Claim**: `gh api repos/qhamza/cassetto/issues/<n>/assignees -f 'assignees[]=qhamza'`, the session's first write.
- **Resolve**: comment with the answer, close the issue, then append a context pointer (gist + link) to the map's Decisions-so-far.
