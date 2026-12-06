# agent-roles

A role library for coding agents in [Herdr](https://herdr.dev), with a `/team` lead agent for Claude Code.

You run `/team` in a Claude Code tab in Herdr and give it a GitHub issue, a Jira ticket and/or plain instructions. The lead reads the task, decides which roles it needs, shows you the plan, and then runs each role as its own agent **in its own Herdr tab**. Agents report back to the lead, which passes review and test findings to the implementer until the work is done. Nothing is pushed or posted without your say-so.

## Roles

| Template | Role | Model | Writes code? |
|---|---|---|---|
| `team-architect` | Plans how a task fits the architecture, or reviews a change's design | opus | No |
| `team-implementer` | Makes the changes in its own git worktree and commits them | opus | Yes |
| `team-code-reviewer` | Reviews the diff for correctness, security, tests and style | opus | No |
| `team-tester` | Runs the tests and exercises the real app against the acceptance criteria | sonnet | No |
| `team-security-reviewer` | Reviews for vulnerabilities against OWASP Top 10, API Security Top 10, ASVS, CWE Top 25, and data-protection standards | opus | No |
| `team-performance-tester` | Measures Core Web Vitals and backend performance (API latency, database queries, messaging) against a baseline | sonnet | No |

The lead always picks a core pipeline for the kind of task (e.g. implementer → tester + code reviewer). It adds the security reviewer and performance tester only when the task or the code it touches calls for them: for example auth, untrusted input or new dependencies for security; slowness, queries, rendering or queues for performance. The plan you approve says why each specialist was or wasn't included. The routing rules are in `claude/skills/team/SKILL.md`.

## Requirements

- Herdr desktop (provides `hc` and `herdr-app`)
- Claude Code (`claude`)
- git
- For GitHub issues: the GitHub MCP server connected in Claude Code
- For Jira tickets: a Jira/Atlassian MCP server connected in Claude Code

## Install

```sh
git clone <this repo> ~/git/herdr/agent-roles
~/git/herdr/agent-roles/install.sh
```

This symlinks:
- `herdr-templates/*.md` into `~/.config/herdr-core/templates/` (Herdr only reads templates from there)
- `claude/skills/team` into `~/.claude/skills/team`

Because they are symlinks, `git pull` updates everything. Existing files with the same names are moved aside to `*.backup.<timestamp>`, never overwritten. Remove the links with `./install.sh --uninstall`.

## Use

1. In Herdr, open a tab in your project's repo and start `claude`.
2. Run `/team`, optionally with the task: `/team owner/repo#123`, `/team ABC-123`, or `/team add rate limiting to the login endpoint`.
3. Without arguments, it asks where the context is (GitHub issue, Jira ticket, inline instructions; pick any combination).
4. Approve the plan. The agents open in their own tabs, named `<slug>-<role>`: `arch`, `impl`, `review`, `test`, `sec` or `perf`.
5. When it's done, choose: push and open a PR, keep the branch, or make more changes.

Work happens on branch `team/<slug>` in a worktree at `<repo>/.team/<slug>/worktree`. Reports go to `<repo>/.team/<slug>/reports/`. `.team/` is added to `.git/info/exclude`, so it's never committed.

## Customising

- **Models and permissions**: edit the `command:` line in a template (a plain string, e.g. `claude --model sonnet`).
- **Role behaviour**: edit the template body.
- **Which roles run for which kind of task**: edit the routing table in `claude/skills/team/SKILL.md`.
- **New roles**: add `herdr-templates/team-<role>.md`, rerun `install.sh` (new files need linking; edits to existing ones don't), then add the role to the roles table and the routing rules in `SKILL.md`.

## Notes

- The agents end when the lead's session ends.
- The implementer runs with `--permission-mode acceptEdits`, so file edits are auto-approved. Shell commands still ask for approval in that agent's tab, and Herdr flags the tab when an agent is waiting for you.
- Remote machines: `hc run --on <machine>` runs agents elsewhere. Install this repo on that machine too.
