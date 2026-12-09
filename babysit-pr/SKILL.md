---
name: babysit-pr
description: Use when opening a new PR, and automatically after making one.
---

# Babysit PR

Keep looping over a PR until CI passes and an Greptile gives 5/5, if it approves at all

Find the PR first: use the number or URL the user gave, or else the PR for the
current branch (`gh pr view --json number,url,headRefName,baseRefName`).
Check out its head branch before you change anything. If no PR exists, open it
as below.

## Opening the PR

Don't wait for reviews before opening the PR. Start all three at once:

1. Commit everything (including the comment-remover's changes) and push the
   branch.
2. **Sol review**: start it as the `sol-review` skill says.
3. **Local Greptile review**: from the checkout, run as a background Bash task
   and pass its ID to `t3_background_wait`:
   ```sh
   git fetch origin <base> && greptile review --agent --branch origin/<base> > "<scratchpad>/greptile-local.txt" 2>&1
   ```
   `<base>` is the branch the PR merges into: the default branch, or the
   parent branch for a stacked PR. Always pass the freshly fetched
   `origin/<base>`, never a bare `master`: greptile resolves a bare name to
   the local branch, which is often days old, and then reviews everyone
   else's merged commits as if they were part of this PR.
   It reviews the commits between the merge base and `HEAD` as they are when
   it starts, ignores uncommitted edits, and finishes in a few minutes. If
   `greptile` is missing or `greptile whoami` says "Not signed in", skip this
   review and say so in your report; don't try to sign in yourself.
4. **The PR**: open it now (repo PR template, short description) while both
   reviews run.

When each review finishes, handle its findings the same way: fix every P0 and
P1 (ask the user before dismissing one), use judgement on P2/P3, one commit per
fix, then push. Then update the PR description (`gh pr edit --body-file`) with
a "Pre-PR review" section that lists every finding from each reviewer:

- **Fixed:** <finding> (<reviewer>) — <commit or one-line what changed>
- **Dismissed:** <finding> (<reviewer>) — <one-line reason>

If the local Greptile review failed or was skipped, say that in the section
instead of leaving it out. Then go into the loop.

## The loop

Run every step on each pass, then wait for new CI or review activity and start again.

1. Update to the latest base only when the PR has merge conflicts or a CI
   failure that master already fixed. Don't merge master in just because it
   moved: each merge re-runs CI and Greptile. babysit-merge updates the branch
   once, right before merging.
2. CI - wait for it to be all green or fix the failing checks. When a check
   fails, read `gh run view <run-id> --log-failed` before you push anything
   else, review fixes included: a push on top of an unread red check only
   re-runs it.
3. Read everything the Greptile posted since your last pass.
For each comment from an automated reviewer (coderabbitai, greptile-apps, ...):
- **Valid** (a real bug, a real risk, or a clear improvement in scope): fix it,
  push.
- **Not valid** (wrong, out of scope, or a style choice that goes against the
  repo's conventions): don't change code. Reply to the reviewer with a short,
  specific reason, sign with -- <your model name>.

Don't reply to the same comment twice, and don't argue in circles. If the
reviewer pushes back on a point you already answered and you still disagree,
leave it for the human (see Stop).

Record the reviewer's latest score. For Greptile run
`~/skills/babysit-pr/greptile-status.sh <pr>`: it prints the score, impact and
every unresolved Greptile thread as plain text. Don't scrape the HTML comment
yourself.

4. Wait, then repeat. To wait for Greptile, always use the shared poller:
   `~/skills/babysit-pr/greptile-status.sh --wait <pr>`. Every waiter on the
   machine registers its PR with one background poller, which fetches the
   "Greptile Review" check run for all watched PRs in a single GraphQL call
   every 30s, so parallel sessions don't each hit the API. It follows new
   pushes to the PR, and when the review of the head completes (or the PR is
   merged or closed) it prints the same status as above and exits 0. It gives
   up after 30 minutes (`--timeout SECS`), or after 5 minutes if Greptile never
   starts on the head, and then exits 2. Run it as a background Bash task and
   pass its returned ID to `t3_background_wait` (or your harness's
   equivalent). Don't write your own sleep loops or re-run the status script by
   hand to poll. For CI, use your harness's PR-watch tool if it has one.

If greptile hasn't started within 5 minutes you can prod it by commenting
@greptile on the PR.

## Stop

- **Done:** CI is all green, the score is 5/5 (or the bot approved with nothing
  actionable left), and there are no merge conflicts. Being behind master is
  fine. Report the PR URL, what you
  fixed, and what you rebutted.
- **Hand back to the user** when: the same CI failure survives 3 fix attempts;
  a fix needs a product or design decision; you need secrets or permissions you
  don't have; a human reviewer asked for changes; or the bot and you are stuck
  disagreeing. Say exactly what is blocking.

## Rules

- Keep commits small, one per fix, with clear messages. Follow the repo's
  commit conventions.
- Run the tests, and lint locally before every push when you can.
- Stay inside the PR's scope. Don't refactor unrelated code to please a bot.
- Never merge the PR unless the user asked you to.
