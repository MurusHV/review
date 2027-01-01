set +e
/tmp/reuse-venv/bin/reuse lint > /tmp/reuse-lint.log 2>&1
rc=$?
cat /tmp/reuse-lint.log
if [ "$rc" -ne 0 ]; then
  tail -80 /tmp/reuse-lint.log | while IFS= read -r line; do
    echo "::error::$line"
  done
  exit "$rc"
fi

