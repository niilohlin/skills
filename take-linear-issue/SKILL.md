---
name: take-linear-issue
description: Update or create a Linear issue, assign it to the user, set it to In Progress and put it in the team's current cycle.
disable-model-invocation: true
---

# Take Linear issue

Input: a Linear issue identifier or URL to update, or a description of a new
issue (title, optionally team and details). If there's no input, use the
current conversation to work out what the issue is about.

Use the Linear MCP tools (`mcp__claude_ai_Linear__*`; load them with
ToolSearch "linear" if deferred). If Linear isn't connected, tell the user to
authorize the Linear connector and stop.

1. **Find or create the issue.**
   - Identifier or URL given: `get_issue` it.
   - Otherwise: `list_issues` with `query` set to the key words of the title to
     avoid duplicates. If a clear match exists, use it. If not, create it with
     `save_issue` (`title`, `team`, short `description`). Pick the team from
     the user's input or from `list_teams` (the team the user is in); ask only
     if it's genuinely ambiguous.
2. **Find the current cycle.** `list_cycles` with `teamId: <issue's team>`
   and `type: "current"`. If the team has no active cycle, skip the cycle and
   tell the user.
3. **Update it** with one `save_issue` call: `id`, `assignee: "me"`,
   `state: "In Progress"` and `cycle: <current cycle id>`. If the team has
   no "In Progress" status, use its status of type `started` from
   `list_issue_statuses`.
4. **Report** the issue's full URL, title, status and cycle, and whether it
   was created or updated.
