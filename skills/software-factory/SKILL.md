---
name: software-factory
description: Run a large change as a "software factory" — one lead agent that talks to the human and orchestrates a swarm of named agents (lanes, reviewers, deployed verifiers, a merge train) through herdr, with shared rule and state files, watchers, and measured gates. Use when the user says "software factory", "/software-factory", "run this as a swarm", "set up the swarm", or wants one agent to drive many others on a multi-day change and report back in plain words.
---

# Software factory

One human, one lead agent, many worker agents. The human talks only to the lead. The lead writes no product code: it decides, routes, checks claims and reports. Workers own code, reviews, measurements and merges. Files are the bus; prompts go point to point.

Use it for work that is too big for one context and too risky to trust without measurement: a rewrite, a migration, a release. Do not use it for a change one agent can finish in an afternoon.

## The roles

| Role | Does | Never does |
| --- | --- | --- |
| **Human** | Sets the goal and the fixed decisions. Rules on anything visible to users, irreversible, or out of scope. Presses the release button. | Read agent panes. |
| **Lead** | Talks to the human. Rules on questions. Routes work. Checks every claim against evidence. Keeps the decision log. | Write product code, merge, release. |
| **Conductor** | Every 15 minutes reads the reports and the state file, finds the idle or stalled agent and prompts it. | Route units or relay rulings. |
| **Lanes** (2 to 5) | Own an area of the code. Build units failing-first. Hand to a reviewer. | Merge their own product PRs. |
| **Reviewers** (2) | Read whole diffs, run mutations, write `APPROVE` or `FIX` with the head sha. | Approve on a reading when a measurement was possible. |
| **Verifiers** (1 or 2) | Measure behaviour on a real deployment: head against main against the last release. Own the gate scripts. | Share a deployment with another agent. |
| **Train** | The only door for product PRs. Opens them, reads every gate line on the exact head, merges. | Merge on "it should be fine". |
| **Audit / docs agents** | Tests-only, docs, changesets, the human's review notes. They merge their own PRs. | Touch product code. |

Name each agent after its job. Split reviewers and verifiers by area so no one is the queue for everything.

## The files (one state directory, outside the repo)

- `COMMON.md` — the rules every agent re-reads after a compaction: the goal, fixed decisions, hard limits, gates, how to hand off. Guidelines by default; a short list of HARD limits with no exceptions (who may release, no polling of the forge, no touching another worktree, no secrets).
- `LEAD-QUESTIONS.md` — `## Open` (questions with their evidence) and `## Decided` (newest first, timestamped). **The lead writes the decision here first, then prompts.** A ruling that is only in a prompt is lost at the next compaction.
- `report-<agent>.md` — each agent's memory: `## Resume notes` at the top (role, worktree, branches, next steps in order, gotchas), then open PRs, needs, and status lines (`READY`, `APPROVE #n @sha`, `VERIFY #n @sha: PASS`).
- `LEAD-RESUME.md` — the lead's one-line-per-event log.
- `HUMAN-REVIEW.md` — what the human reads before pressing the button: decisions waiting, what ships, what is stated as a limit, what is not in, what nobody can vouch for.
- `PROBES.md`, `RUNTIME-FACTS.md` — measured facts about the platform, with how they were measured.
- `github/state.md` — one script refreshes it every few minutes with a single query. Nobody else polls. It can be stale: the train reads the forge directly before a merge.
- `prompts/` — the watcher scripts and hold files (`.train-hold`, `merge-with`).

Shared files are appended to, never rewritten blind. Snapshot the directory every few minutes.

## How the lead drives (herdr)

```sh
T(){ perl -e 'alarm shift; exec @ARGV' "$@"; }      # every call gets a timeout
T 10 herdr agent list | jq -r '.result.agents[]|"\(.name):\(.agent_status)"'
T 12 herdr agent prompt <name> '<one job, plain words, single quotes>'
T 10 herdr agent read <name> --source visible | tail -20
```

- **One job per prompt, and wait for the acknowledgement.** Messages queue and arrive out of step. An agent sent five things runs stale ones for hours.
- A prompt says: the decision (with its time, so it can be found in the log), the exact branch and sha, what PASS means, who gets the line, and what not to do.
- Plain words. No backticks or `$` inside the quoted prompt.
- Hand-offs go direct (owner to reviewer to verifier to train). The lead is not a relay.

## Watchers (start once, keep alive)

- **drive** — nudges an idle agent that still has work in its report.
- **compact-watch** — at about 80% context tells the agent to write `## Resume notes` and a checkpoint line, then compacts it and tells it to re-read `COMMON.md` and its notes. The lead is compacted the same way.
- **state-watch** — the one forge query, into `github/state.md`.
- **lead-tick** — every 20 minutes prompts the lead: "look at merges, open PRs, idle or stuck agents, the train; fix what is stuck; say only what changed".
- **batt-watch**, **snap-watch**, `caffeinate` — the machine must not sleep; a sleep voids every in-flight run.

After a sleep or crash: restart the watchers, re-name agents by pane, tell agents their in-flight runs are void.

## How the human and the lead talk

- The human's messages are short and often mid-thought. Read them as direction, act, and say what you understood. If a message is ambiguous between two readings, take the cheap reversible one and say which.
- **Updates: what changed first, in plain words, short.** Tables for comparisons. No time targets you cannot keep; give honest ranges when asked "are we nearly done".
- **Admit misses in the same message they are found.** Name whose miss it was, including your own.
- Bring a decision with: the measured fact, the options, the cost of each, and a recommendation. Default every waiting decision to "no" and act on none.
- When the human asks "is X fixed?" and nobody measured it, the answer is "not known, measuring", then a number.
- Say plainly what is not essential when asked. Do not defend scope the human added.

## Gates

A product PR merges only with all of these written against **the exact head that merges**:

1. A reviewer's `APPROVE` on that head (by diff is fine for a changeset-only or script-only commit).
2. CI green, every own job, required or not. A slow non-required job may be "named" by the lead so the train does not wait for it; a red one always holds.
3. Zero unresolved review threads. Real ones are fixed with a test; the rest are resolved with a written reason.
4. For anything that changes behaviour: a verifier's line from a real deployment, head against main against the release.

Tests-only, docs-only and changeset-only PRs: the owner merges on the reviewer's line.

"Carries by diff" is allowed when the diff between the gated head and the merging head touches nothing the gate exercises, and the gate's owner says so.

## Evidence rules (each one cost a wrong ruling)

- **Probe with the real thing.** A fix whose tests use a hand-written fake passed review and did nothing in production; the deployed gate with a real client caught it. For anything a browser does, drive the real hook.
- **Get the release column first.** A difference is only a regression if the last release does not do it.
- **A zero only counts beside a non-zero control** in the same cell. Validate every detector on a case known to fail.
- **One noisy run proves nothing.** State the sample size; a rare window gets at least 20 runs, a flaky cell 64.
- **Every cost number states its window** and its meter. Two meters are not one comparison.
- **Do not name a cause before the control and a state dump exist.**
- **One deployer per deployment.** A gate line names the deployment and the version that served the requests.
- **Kill only your own processes**, by PID or directory.
- **A question for the lead comes with its evidence** (the doc sentence, the release's behaviour, the count). The lead does not rule blind.
- "Read from the code" is a lead for a probe, not a result.

## Scope control

- Fixed decisions are written once and not reopened by agents.
- A finding gets one of: fixed now (with its gate), stated as a limit (a sentence in the notes and a changeset line), or a tracked row for after the release (owner, size, what was measured). Nothing is left as "probably fine".
- From the second review round, a thread holds a merge only for a loss, a double run, a failed start or a hang.
- A risky fix gets one more round; if it is not clean it is out of the release and first after it.
- When the human adds work late, re-open the release honestly: say the new finish time and what could be cut.

## Closing a release

1. A short round on the release commit: the verifiers' gate cells, the real-hook cells, the fuzz, the nightly with deployed suites.
2. A changeset and docs read of the final commit: does each fix carry its line, is any merged sentence now false.
3. `HUMAN-REVIEW.md` brought to that commit, and review notes posted in the chat: decisions waiting, what ships, stated limits, what is not in, what nobody can vouch for, docs to merge, the lead's own misses.
4. Agents delete their probe deployments, write a last line in their reports and stop. The lead closes them and stops the watchers.
5. The lead never merges or publishes the release. The human does.

## Starting one

1. Agree with the human: the goal in two sentences, the fixed decisions, the hard limits, the baseline to compare against (a release tag).
2. Create the state directory with `COMMON.md`, `LEAD-QUESTIONS.md`, and one brief per agent.
3. Give each agent its own git worktree and its own deployment name prefix.
4. Start the agents in herdr, name them, start the watchers and `caffeinate`.
5. Prompt each agent to read `COMMON.md` and its brief, then take the first item with its name on it.
6. From then on: decide in the file, prompt once, verify the claim, tell the human what changed.

## Scripts

`scripts/` holds the three watchers this was run with, as starting points (macOS, `herdr`, `jq`). Set `FACTORY_STATE` to the state directory; `drive.sh` also needs `FACTORY_LANES` (agents nudged when idle) and optionally `FACTORY_GATED` (reviewers, verifiers, the train: nudged only after an error or a sleep).

- `scripts/drive.sh` — nudges an agent whose turn ended with work left, and resumes agents after a network error or a sleep.
- `scripts/compact.sh <agent>` — checkpoint the report, `/compact`, resume. If an agent is already past its limit this cannot work: kill it, send `/compact <keep text>` by hand, then Enter.
- `scripts/lead-tick.sh` — the 20-minute tick for the lead.

Run each with `nohup` in the background, plus one `caffeinate -dims`.
