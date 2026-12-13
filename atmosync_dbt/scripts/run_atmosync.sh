
#!/bin/bash

set -euo pipefail

PROJECT_DIR="$HOME/Documents/AtmoSync-Micro-Climate-Analytics/atmosync_dbt"
VENV_DIR="$HOME/dbt-atmosync-env"

cd "$PROJECT_DIR"
source "$VENV_DIR/bin/activate"

mkdir -p "$PROJECT_DIR/logs/automation"

LOG_FILE="$PROJECT_DIR/logs/automation/dbt_$(date +%Y%m%d_%H%M%S).log"

exec >> "$LOG_FILE" 2>&1

echo "======================================"
echo "AtmoSync Automated dbt Execution"
echo "Started: $(date)"
echo "======================================"

export DBT_ENGINE_MANAGE_STATE=0

if dbt build; then
    echo "RESULT: SUCCESS"
else
    STATUS=$?
    echo "RESULT: FAILED (exit code $STATUS)"
    echo "Finished: $(date)"
    exit "$STATUS"
fi

echo "Finished: $(date)"
echo "======================================"


