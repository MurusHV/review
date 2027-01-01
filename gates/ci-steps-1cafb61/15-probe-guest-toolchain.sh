set -euo pipefail
export PATH="/opt/musl/bin:$PATH"
gcc=$(command -v aarch64-linux-musl-gcc || true)
cbq_wrapper=0
link_probe=not-run
if [ -n "$gcc" ]; then
  printf '#include <linux/pkt_sched.h>\nint x = TC_CBQ_MAXPRIO;\n' | "$gcc" -E -x c - >/tmp/musl-pkt.h 2>/dev/null || true
  cbq_wrapper=$(grep -c TC_CBQ_MAXPRIO /tmp/musl-pkt.h 2>/dev/null || true)
  if link_probe_out=$(printf '#include <setjmp.h>\n#include <stdio.h>\nint main(void) { sigjmp_buf env; return sigsetjmp(env, 0) + (printf("probe") < 0); }\n' | "$gcc" -static -x c - -o /tmp/musl-link-probe 2>&1); then
    link_probe=ok
  else
    link_probe="FAILED: $(printf '%s' "$link_probe_out" | tr '\n' '|')"
  fi
fi
echo "::notice title=Guest toolchain::musl gcc=${gcc:-MISSING}; CBQ wrapper=$cbq_wrapper; static link=$link_probe"
{
  echo "### Guest toolchain probe"
  echo "- guests HEAD: $(git -C guests rev-parse --short HEAD)"
  echo "- guests script: $(git -C guests show -s --format=%s HEAD)"
  echo "- service-vm HEAD: $(git -C service-vm rev-parse --short HEAD)"
  echo "- musl gcc: ${gcc:-MISSING}"
  echo "- wrapper: $(sed -n '2p' "${gcc:-/dev/null}" 2>/dev/null || true)"
  echo "- CBQ header: $(grep -c TC_CBQ_MAXPRIO /opt/alpine-musl/usr/include/linux/pkt_sched.h 2>/dev/null || true)"
  echo "- CBQ via wrapper: $cbq_wrapper"
} | tee -a "$GITHUB_STEP_SUMMARY"
test -n "$gcc"

