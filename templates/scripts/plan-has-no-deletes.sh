set -euo pipefail

jq -e "[.resource_changes[]?.change.actions[]? | select(. == \"delete\")] | length == 0" >/dev/null
