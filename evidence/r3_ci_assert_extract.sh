grep -q "running at EL2" /tmp/test-run.log
grep -q "\[switch 1[01]\]" /tmp/test-run.log
grep -q "vm=0 counter=" /tmp/test-run.log
grep -q "vm=1 counter=" /tmp/test-run.log
grep -q "TEST PASS" /tmp/test-run.log
if grep -qiE "panic|unexpected sync trap|abort" /tmp/test-run.log; then
  echo "unexpected panic/trap output" >&2
  exit 1
fi
awk '
  /^\[switch / {
    vm = ""; counter = "";
    if (match($0, /vm=[01]/)) {
      vm = substr($0, RSTART + 3, 1);
    }
    if (match($0, /counter=[0-9]+/)) {
      counter = substr($0, RSTART + 8) + 0;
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
