#!/bin/bash
# Wakes the lead every 20 minutes to look at the state (the lead only acts when prompted). Never touches GitHub.
while true; do sleep 1200
  perl -e 'alarm 20; exec @ARGV' herdr agent prompt lead "tick: 20-minute check. Look at merges, open PRs, the rehearsal number, idle or stuck agents, the train; fix what is stuck; say only what changed." >/dev/null 2>&1
done
