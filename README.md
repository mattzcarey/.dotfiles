# Skills

The agent skills I like and use, one folder each under `skills/`.

| Skill | What it does | From |
|---|---|---|
| `bro` | Restates the last message in plain language | Dillon Mulroy |
| `chrome-cdp` | Inspects and drives a page open in local Chrome | Petr Baudis |
| `codex-review` | Sends a plan to a second model through OpenCode and revises it until approved | |
| `coding-standards` | Correct-by-construction TypeScript standards | Dillon Mulroy, adapted |
| `curl` | Sets a fixed user agent for web requests | |
| `diagnose` | Disciplined loop for hard bugs and performance regressions | Matt Pocock |
| `domain-modeling` | Builds a project's glossary and decision records | Matt Pocock, adapted |
| `effect-service-design` | Designs and audits Effect services | Dillon Mulroy |
| `grill-me` | Starts `grilling` on a plan or design | Matt Pocock, adapted |
| `grill-with-docs` | Grills a plan against the project's docs, and updates them | Matt Pocock |
| `grilling` | Interviews you until a plan holds up | Matt Pocock, adapted |
| `improve-codebase-architecture` | Finds shallow modules worth deepening | Matt Pocock |
| `install-anti-slop` | Installs the anti-slop Oxlint rules in a repo | Dillon Mulroy |
| `product-description` | Documents a product's behaviour from the user's side | Steve Ruiz |
| `prototype` | Builds a throwaway prototype to answer a design question | Matt Pocock |
| `review-fix` | Turns review comments on a PR or MR into a plan, fixes and a push | |
| `software-factory` | Runs a large change as a swarm of agents under one lead | |
| `tdd` | Red-green-refactor loop | Matt Pocock |
| `tech-spec` | Writes a typed call-stack architecture handoff | Dillon Mulroy |
| `thermo-nuclear-code-quality-review` | Extremely strict maintainability review | Cursor |
| `unslop` | Cuts AI tells from writing | Lauren Tan |
| `work` | Research, plan and implement, with an optional worktree | |
| `writing-pr` | Writes PR titles and bodies | Luke Parker |
| `zoom-out` | Maps the modules around unfamiliar code | Matt Pocock |

Skills from other people keep their `SOURCE.md` with the upstream link and revision, and their `LICENSE` where there is one.

## Use them in Claude Code

```bash
mkdir -p ~/.claude/skills
ln -sfn "$PWD"/skills/* ~/.claude/skills/
```
