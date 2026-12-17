set -o pipefail
timeout 60s make test-inject 2>&1 | tee /tmp/test-inject.log

