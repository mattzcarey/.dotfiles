#!/bin/bash
# Nudge agents whose turn ended before their work is done. Never touches GitHub.
S=${FACTORY_STATE:?set FACTORY_STATE to the state directory}; L=$S/prompts/drive.log
lanes="${FACTORY_LANES:?names of the lane agents}"   # nudged whenever idle for two polls
gated="${FACTORY_GATED:-}"                        # idle is normal: nudged only after an error or a gap
T() { perl -e 'alarm shift; exec @ARGV' 20 "$@"; }    # macOS has no timeout(1)
st() { T herdr agent list 2>/dev/null | jq -r --arg n "$1" '.result.agents[]|select(.name==$n)|.agent_status'; }
errored() { T herdr agent read "$1" --source visible 2>/dev/null | grep -v '^\s*$' | tail -12 | grep -qE 'Error: (Request timed out|Connection error)|ECONNREFUSED|ECONNRESET|fetch failed|worker_exceeded_resources|"status":50[0-9]|error_code":1102|Overloaded|overloaded_error'; }
go() { echo "$(date '+%d %H:%M') $2 $1" >> $L; T herdr agent prompt "$1" "$3" >/dev/null 2>&1; sleep 5; [ "$(st $1)" != "working" ] && T herdr agent send-keys "$1" Enter >/dev/null 2>&1; }
RESUME="Your last request was cut off (a network error or the machine slept). Continue now: check git status in your worktree, re-run anything that was cut off, kill leftover processes of yours, re-read your Resume notes, then do your next step. Do not poll GitHub: read github/state.md."
NUDGE="Your turn ended but your lane is not finished (see SWARM.md). Re-read your Resume notes, read github/state.md and conductor.log (do not poll GitHub), and do the next step now. If you are waiting on a reviewer, verify or the train, start your next unit. Stop only when 'blocked on <who/what>' or 'needs a ruling' is written in your report."
sleep 60; last=$(date +%s)
while true; do
  now=$(date +%s); gap=$((now-last)); last=$now
  [ $gap -gt 1200 ] && echo "$(date '+%d %H:%M') GAP ${gap}s (machine slept?)" >> $L
  for a in $lanes $gated $(cat $S/prompts/extra-agents 2>/dev/null); do
    s=$(st $a); [ -z "$s" ] && continue
    [ "$s" = "working" ] && { echo 0 > $S/prompts/.idle-$a; continue; }
    if [ $gap -gt 1200 ] || errored $a; then echo 0 > $S/prompts/.idle-$a; go $a resume "$RESUME"; continue; fi
    case " $gated " in *" $a "*) continue;; esac
    tail -3 $S/report-$a.md 2>/dev/null | grep -qE '^(ALL DONE|PARKED)' && continue
    c=$(( $(cat $S/prompts/.idle-$a 2>/dev/null || echo 0) + 1 )); echo $c > $S/prompts/.idle-$a
    [ $c -ge 2 ] && { echo 0 > $S/prompts/.idle-$a; go $a nudge "$NUDGE"; }
  done
  sleep 420
done
