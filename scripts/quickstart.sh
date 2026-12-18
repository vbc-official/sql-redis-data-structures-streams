#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="065"
SKILL_SLUG="sql-redis-data-structures-streams"
REPO_URL="https://github.com/vbc-official/sql-redis-data-structures-streams.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Workload Type" "Caching, rate limiting, leaderboards, pub/sub, or consumer-group Streams."
  printf '  - %s: %s\n' "Data Scale & Key Sizes" "Estimated key count, member count per key, and average value bytes."
  printf '  - %s: %s\n' "Durability & Persistence" "Acceptable data loss on restart (none -> AOF/RDB, cache -> none)."
  printf '  - %s: %s\n' "Memory Budget" "Available Redis RAM and cluster/single-node topology."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Data structure and key-naming specification with TTLs."
  printf '%s\n' "2. [ ] Redis config snippet (maxmemory, maxmemory-policy, lazyfree, AOF/RDB)."
  printf '%s\n' "3. [ ] Atomic Lua script or pipeline pattern for multi-step operations."
  printf '%s\n' "4. [ ] Monitoring checklist (SLOWLOG, used_memory, evicted_keys, XPENDING)."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
