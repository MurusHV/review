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
              # N-7: a full 1 ms quantum yields thousands of increments; a
              # quantum eaten by the switch path yields ~0. The floor is far
              # below the observed minimum so slow CI runners do not false-fail.
              if (vm in last && counter < last[vm] + 100) {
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
