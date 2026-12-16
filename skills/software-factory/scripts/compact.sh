#!/bin/bash
# compact.sh <agent> [resume-prompt-file]: checkpoint the report, /compact, resume.
S=${FACTORY_STATE:?set FACTORY_STATE to the state directory}; a=$1; L=$S/prompts/drive.log; lock=$S/prompts/.compacting-$a
[ -e $lock ] && exit 0; touch $lock; trap "rm -f $lock" EXIT
st() { herdr agent list | jq -r --arg n "$a" '.result.agents[]|select(.name==$n)|.agent_status'; }
ctx() { herdr agent read $a --lines 6 2>/dev/null | grep -oE "[0-9.]+%/[0-9.]+[MK]" | tail -1 | cut -d% -f1; }
r=$S/report-$a.md;
tag="CHECKPOINT $(date '+%d-%H%M')"
parked=0; tail -3 $r 2>/dev/null | grep -qE '^(PARKED|ALL DONE)' && parked=1
mark=$S/prompts/.checkpointed-$a; recent=0; [ -n "$(find $mark -mmin -30 2>/dev/null)" ] && recent=1; [ $recent = 1 ] && parked=2
echo "$(date '+%d %H:%M') compact $a start ctx=$(ctx)" >> $L
[ $parked = 0 ] && herdr agent prompt $a "Lead: your context is at or above 80%, so you will be compacted. Stop starting new work NOW: finish only the command that is running, commit work in progress, read nothing more, then write a section '## Resume notes' at the top of $r with everything you need to carry on with no memory of this session: your role and brief file, worktree and branches, every open PR with its state and what it waits on, decisions made and why, things you promised other agents, the exact next steps in order, and gotchas you learned. Then append the single line '$tag' at the very end of the report and stop. Do nothing else after that line." >/dev/null 2>&1
if [ $parked = 0 ]; then sleep 8; [ "$(st)" != "working" ] && herdr agent send-keys $a Enter >/dev/null 2>&1
for i in $(seq 1 90); do sleep 20; grep -q "^$tag" $r 2>/dev/null && [ "$(st)" != "working" ] && break; done; fi
[ $parked != 0 ] || grep -q "^$tag" $r 2>/dev/null || { echo "$(date '+%d %H:%M') compact $a: no checkpoint after 30m, skipped" >> $L; exit 1; }
[ $parked = 0 ] && touch $mark
for try in 1 2 3; do
[ "$(st)" = "working" ] && { herdr agent send-keys $a esc >/dev/null 2>&1; sleep 3; }
herdr agent prompt $a "/compact Keep: who you are and your brief, your worktree and branches, open PRs and their state, the rules in $S/COMMON.md, the Resume notes in $r, and the exact next steps." >/dev/null 2>&1
sleep 6; herdr agent send-keys $a Enter >/dev/null 2>&1
for i in $(seq 1 40); do sleep 15; c=$(ctx); [ "$(st)" = "working" ] && continue; { [ -z "$c" ] || [ "${c%.*}" -lt 40 ]; } && herdr agent read $a --lines 30 2>/dev/null | grep -q "Compacted from" && break; done
c=$(ctx); { [ -z "$c" ] || [ "${c%.*}" -lt 60 ]; } && break; echo "$(date '+%d %H:%M') compact $a try $try did not compact (ctx=$c)" >> $L
done
echo "$(date '+%d %H:%M') compact $a done ctx=$(ctx)" >> $L
c=$(ctx); { [ -z "$c" ] || [ "${c%.*}" -lt 60 ]; } && rm -f $mark
[ $parked = 1 ] && exit 0   # a parked agent is compacted without waking it
if [ -n "$2" ] && [ -f "$2" ]; then msg=$(cat "$2"); else msg="Lead: you were compacted. Re-read $S/COMMON.md (all sections, including the ones added at the end), your brief, and the Resume notes at the top of $r, check the real state with git and gh, then carry on from your next step."; fi
herdr agent prompt $a "$msg" >/dev/null 2>&1; sleep 8; [ "$(st)" != "working" ] && herdr agent send-keys $a Enter >/dev/null 2>&1
