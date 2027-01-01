export PATH="/opt/musl/bin:$PATH"
echo "guests HEAD: $(git -C guests rev-parse --short HEAD)"
echo "musl gcc: $(command -v aarch64-linux-musl-gcc || echo MISSING)"
echo "musl CBQ header: $(grep -c TC_CBQ_MAXPRIO /opt/alpine-musl/usr/include/linux/pkt_sched.h 2>/dev/null || true)"
out=$(MUSL_BIN=/opt/musl/bin USER_CROSS_COMPILE=aarch64-linux-musl- ./guests/scripts/build-all.sh 2>&1) || {
  printf '%s\n' "$out" | tail -50
  err=$(printf '%s\n' "$out" | grep -E '^[A-Za-z0-9_.-]+: ' | tail -n 1 || true)
  if [ -z "$err" ]; then
    err=$(printf '%s\n' "$out" | tail -n 1)
  fi
  echo "::error::${err:0:1800}"
  diag=$(printf '%s\n' "$out" | grep -E 'error:|collect2:|cannot find|undefined reference|ld: |Error [0-9]|make: \*\*\*' | tail -30 | tr '\n' '|')
  echo "::error::guest build failed: ${diag:0:1800}"
  exit 1
}
printf '%s\n' "$out"

