set -o pipefail
timeout 30s make test-run 2>&1 | tee /tmp/test-run.log

