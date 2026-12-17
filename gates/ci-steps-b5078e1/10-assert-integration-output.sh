set -euo pipefail
grep -q "running at EL2" /tmp/test-run.log
grep -q "\[switch 1[01]\]" /tmp/test-run.log
grep -q "vm=0 counter=" /tmp/test-run.log
grep -q "vm=1 counter=" /tmp/test-run.log
grep -q "TEST PASS" /tmp/test-run.log
if grep -qiE "panic|unexpected sync trap|abort|guest fault|all VMs halted" /tmp/test-run.log; then
  echo "unexpected panic/trap/fault output" >&2
  exit 1
fi
awk '
  function hex2dec(h,   i, c, v, d) {
    v = 0;
    for (i = 1; i <= length(h); i++) {
      c = substr(h, i, 1);
      d = index("0123456789abcdef", tolower(c)) - 1;
      if (d < 0) { return -1; }
      v = v * 16 + d;
    }
    return v;
  }
  /^\[switch / {
    vm = ""; counter = "";
    if (match($0, /vm=[01]/)) {
      vm = substr($0, RSTART + 3, 1);
    }
    if (match($0, /counter=[0-9]+/)) {
      counter = substr($0, RSTART + 8) + 0;
    }
    # N-20: every switch line reports the previous switch timer
    # reload as `reload=<before>..<after>` (CNTPCT_EL0, hex). The
    # counter is monotonic, so `after` must be >= `before`.
    if (match($0, /reload=0x[0-9a-fA-F]+\.\.0x[0-9a-fA-F]+/)) {
      win = substr($0, RSTART, RLENGTH);
      sub(/^reload=0x/, "", win);
      split(win, rp, /\.\.0x/);
      reload_b = hex2dec(rp[1]);
      reload_a = hex2dec(rp[2]);
      if (reload_b < 0 || reload_a < 0 || reload_a < reload_b) {
        printf "invalid reload window for vm=%s: reload=0x%s..0x%s\n",
               vm, rp[1], rp[2] > "/dev/stderr";
        exit 1;
      }
    }
    if (vm == "" || counter == "") {
      print "unparseable switch line: " $0 > "/dev/stderr";
      exit 1;
    }
    if (vm in last && counter <= last[vm]) {
      printf "counter not strictly increasing for vm=%s (last=%d, now=%d)\n",
             vm, last[vm], counter > "/dev/stderr";
      exit 1;
    }
    # N-7: a full 1 ms quantum yields hundreds of thousands of
    # increments; a quantum eaten by the switch path yields ~0. The
    # floor is far below the observed minimum (350,654 in r4_normal.out)
    # so slow CI runners do not false-fail, yet well above a zero
    # increment (N-19).
    if (vm in last && counter < last[vm] + 100000) {
      printf "counter delta below one quantum for vm=%s (last=%d, now=%d)\n",
             vm, last[vm], counter > "/dev/stderr";
      exit 1;
    }
    last[vm] = counter;
    seen[vm] = 1;
  }
  END {
    if (!(0 in seen) || !(1 in seen)) {
      print "one or both VMs never switched" > "/dev/stderr";
      exit 1;
    }
  }
' /tmp/test-run.log

