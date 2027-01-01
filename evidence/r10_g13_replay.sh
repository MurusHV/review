#!/usr/bin/env bash
# r10 G13 replay: run the two extracted ci.yml steps line by line, recording rc per scenario.
set -u
cd <WS>/murus || exit 70
OUT=<WS>/review/gates/tmp-1cafb61
for step in 17-four-vm-guest-scenarios-make-test-scenario.sh 18-console-scenarios-default-and-non-default-escape.sh; do
  SCRIPT=<WS>/review/gates/ci-steps-1cafb61/$step
  LOG=$OUT/raw/g13-$step.log
  : > "$LOG"
  echo "==== step $step ====" | tee -a "$OUT/g13-summary.txt"
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    echo "---- CMD: $line ----" >> "$LOG"
    start=$(date +%s)
    bash -c "$line" >> "$LOG" 2>&1
    rc=$?
    end=$(date +%s)
    echo "RC=$rc elapsed=$((end-start))s :: $line" | tee -a "$OUT/g13-summary.txt"
  done < "$SCRIPT"
done
echo "ALL-DONE" | tee -a "$OUT/g13-summary.txt"
