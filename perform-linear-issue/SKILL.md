---
name: perform-linear-issue
description: Do a Linear issue end to end - implement it, open the PR with the full-stop skill, move the issue to "In Review" and post the verification video or other proof as a comment on the issue. Use when the user says "perform linear issue", "perform linear task", "do this linear issue", "/perform-linear-issue", or gives a Linear issue ID or URL (e.g. ENG-123, linear.app/...) and asks you to do it.
---

# Perform Linear issue

Input: a Linear issue identifier (`ENG-123`) or URL. Use the Linear MCP tools
(`mcp__claude_ai_Linear__*`; load them with ToolSearch "linear" if deferred).
If Linear isn't connected, tell the user to authorize the Linear connector and
stop.

## 1. Read the issue

1. `get_issue` for the title, description, team, status, branch name
   (`gitBranchName`), attachments and parent/sub-issues.
2. `list_comments` for the discussion. Pass any embedded images to
   `extract_images` and look at them.
3. Work out which repo it belongs to (see the service map in
   `~/work/CLAUDE.md`). Ask the user only if it's genuinely ambiguous.
4. If the issue is unassigned, assign it to `me`, and move it to the team's
   started status ("In Progress"; check `list_issue_statuses` for the team's
   names).

## 2. Do the task with full-stop

Follow the full-stop skill for the whole task. Additionally:

- Branch off latest master/main using the issue's `gitBranchName` so Linear
  links the PR automatically. Also put the identifier (`ENG-123`) in the PR
  title or body.
- full-stop runs the repo's `/verify` skill before the PR if one exists. Keep
  everything it produces as proof: the recording path, screenshots, and its
  pass/fail summary. If the task itself adds or changes a `/verify` skill,
  run it too and keep its output.
- If there is no `/verify` skill, gather other proof yourself: a recording of
  the change in the real app (T3 `preview_recording_start`/`stop`), a
  screenshot, or the relevant test/command output.

Continue to step 3 once the PR is open and babysit-pr has it green.

## 3. Move the issue to In Review

`save_issue` with `id: <identifier>` and `state: "In Review"`. If the team has
no status with that name, pick the team's review status from
`list_issue_statuses` (type `started`, name containing "review"); if none
exists, leave the status and tell the user.

## 4. Post the proof on the issue

For each file (video first, then screenshots), one at a time:

1. `prepare_file_upload` with `filename`, `contentType` (`video/mp4`,
   `video/webm`, `image/png`, ...) and exact `size` in bytes
   (`stat -f %z <file>` on macOS, `stat -c %s` on Linux).
2. Upload within 60 seconds, sending every header from `uploadRequest.headers`
   verbatim:

   ```sh
   curl -fsS -X PUT --data-binary @<file> \
     -H "content-type: ..." -H "x-goog-content-length-range: N,N" \
     -H "cache-control: ..." -H 'Content-Disposition: ...' \
     "<uploadRequest.url>"
   ```

   On 403 or expiry, prepare again and retry.

Then `save_comment` with `issueId: <identifier>` and a short body:

```markdown
PR: <full PR URL>

Verified with `/verify` against <where it ran>: <one-line result>.

<markdown returned by prepare_file_upload for each file>
```

With no files (only command/test output), put the relevant output in a fenced
block instead. Keep it short.

## 5. Report

Give the user the PR URL, the Linear issue URL, its new status, and what proof
was posted.
