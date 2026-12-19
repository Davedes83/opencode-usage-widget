#!/usr/bin/env bash
# Reports OpenCode usage per agent and per model from the local OpenCode SQLite database.
#
# Usage: opencode-usage.sh [today|7d|30d|all] [openrouterApiKey]
# Output: compact JSON on stdout.
#
# Requires: sqlite3, jq
# The database is opened read-only, so it is safe to run while OpenCode
# is using it (WAL mode is supported).
#
# If an OpenRouter API key is provided (2nd arg), real credit/cost data is
# fetched from https://openrouter.ai/api/v1/auth/key and merged into output.

set -euo pipefail

DB="${OPENCODE_DB:-${XDG_DATA_HOME:-$HOME/.local/share}/opencode/opencode.db}"
period="${1:-today}"

# Auto-detect OpenRouter API key from OpenCode's credential table (no separate
# widget config needed - OpenCode already stores it).
openrouter_api_key=""
if [ -f "$DB" ]; then
    openrouter_api_key=$(sqlite3 -readonly "file:${DB}?mode=ro" \
        "SELECT json_extract(value, '\$.key') FROM credential WHERE integration_id = 'openrouter' AND active = 1 LIMIT 1;" 2>/dev/null || true)
fi

case "$period" in
    today)      since=$(date -d 'today 00:00' +%s) ;;
    7d|week)    since=$(date -d '6 days ago 00:00' +%s) ;;
    30d|month)  since=$(date -d '29 days ago 00:00' +%s) ;;
    all)        since=0 ;;
    *)
        printf '{"error":"Unknown period: %s"}\n' "$period"
        exit 2
        ;;
esac

since_ms=$(( since * 1000 ))

if ! command -v sqlite3 >/dev/null 2>&1; then
    printf '{"error":"sqlite3 is not installed"}\n'
    exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
    printf '{"error":"jq is not installed"}\n'
    exit 1
fi

if [ ! -f "$DB" ]; then
    printf '{"error":"OpenCode database not found at %s"}\n' "$DB"
    exit 1
fi

# Token usage and cost live in each assistant message's JSON payload.
TOKEN_SUM="COALESCE(SUM(COALESCE(json_extract(data,'\$.tokens.input'),0)+COALESCE(json_extract(data,'\$.tokens.output'),0)+COALESCE(json_extract(data,'\$.tokens.reasoning'),0)),0)"

read -r -d '' TOTAL_SQL <<SQL || true
SELECT
    COUNT(*) AS messages,
    COUNT(DISTINCT session_id) AS sessions,
    COALESCE(SUM(json_extract(data,'\$.tokens.input')),0) AS tokensIn,
    COALESCE(SUM(json_extract(data,'\$.tokens.output')),0) AS tokensOut,
    COALESCE(SUM(json_extract(data,'\$.tokens.reasoning')),0) AS tokensReasoning,
    COALESCE(SUM(json_extract(data,'\$.tokens.cache.read')),0) AS cacheRead,
    COALESCE(SUM(json_extract(data,'\$.tokens.cache.write')),0) AS cacheWrite,
    ${TOKEN_SUM} AS tokens,
    COALESCE(SUM(json_extract(data,'\$.cost')),0) AS cost
FROM session_message
WHERE type = 'assistant' AND time_created >= ${since_ms};
SQL

read -r -d '' AGENT_SQL <<SQL || true
SELECT
    COALESCE(json_extract(data,'\$.agent'),'unknown') AS agent,
    COUNT(*) AS messages,
    COUNT(DISTINCT session_id) AS sessions,
    COALESCE(SUM(json_extract(data,'\$.tokens.input')),0) AS tokensIn,
    COALESCE(SUM(json_extract(data,'\$.tokens.output')),0) AS tokensOut,
    COALESCE(SUM(json_extract(data,'\$.tokens.reasoning')),0) AS tokensReasoning,
    COALESCE(SUM(json_extract(data,'\$.tokens.cache.read')),0) AS cacheRead,
    ${TOKEN_SUM} AS tokens,
    COALESCE(SUM(json_extract(data,'\$.cost')),0) AS cost
FROM session_message
WHERE type = 'assistant' AND time_created >= ${since_ms}
GROUP BY agent
ORDER BY tokens DESC, cost DESC;
SQL

# Per-model breakdown (shows which provider, e.g. openrouter vs opencode).
read -r -d '' MODEL_SQL <<SQL || true
SELECT
    json_extract(data,'\$.model') AS model,
    COUNT(*) AS messages,
    COUNT(DISTINCT session_id) AS sessions,
    COALESCE(SUM(json_extract(data,'\$.tokens.input')),0) AS tokensIn,
    COALESCE(SUM(json_extract(data,'\$.tokens.output')),0) AS tokensOut,
    COALESCE(SUM(json_extract(data,'\$.tokens.reasoning')),0) AS tokensReasoning,
    ${TOKEN_SUM} AS tokens,
    COALESCE(SUM(json_extract(data,'\$.cost')),0) AS cost
FROM session_message
WHERE type = 'assistant' AND time_created >= ${since_ms}
GROUP BY model
ORDER BY tokens DESC;
SQL

# Per-provider breakdown (aggregate models by providerID).
read -r -d '' PROVIDER_SQL <<SQL || true
SELECT
    COALESCE(json_extract(json_extract(data,'\$.model'),'\$.providerID'),'unknown') AS provider,
    COUNT(*) AS messages,
    COUNT(DISTINCT session_id) AS sessions,
    COALESCE(SUM(json_extract(data,'\$.tokens.input')),0) AS tokensIn,
    COALESCE(SUM(json_extract(data,'\$.tokens.output')),0) AS tokensOut,
    COALESCE(SUM(json_extract(data,'\$.tokens.reasoning')),0) AS tokensReasoning,
    ${TOKEN_SUM} AS tokens,
    COALESCE(SUM(json_extract(data,'\$.cost')),0) AS cost
FROM session_message
WHERE type = 'assistant' AND time_created >= ${since_ms}
GROUP BY provider
ORDER BY tokens DESC;
SQL

# Per-session breakdown (joins session_v2 for session title and model for provider).
read -r -d '' SESSION_SQL <<SQL || true
SELECT
    sm.session_id AS session,
    COALESCE(sv.title, sm.session_id) AS title,
    COALESCE(json_extract(json_extract(sm.data,'\$.model'),'\$.providerID'),'unknown') AS provider,
    COUNT(*) AS messages,
    COALESCE(SUM(json_extract(sm.data,'\$.tokens.input')),0) AS tokensIn,
    COALESCE(SUM(json_extract(sm.data,'\$.tokens.output')),0) AS tokensOut,
    COALESCE(SUM(json_extract(sm.data,'\$.tokens.reasoning')),0) AS tokensReasoning,
    ${TOKEN_SUM} AS tokens,
    COALESCE(SUM(json_extract(sm.data,'\$.cost')),0) AS cost
FROM session_message sm
LEFT JOIN session_v2 sv ON sv.id = sm.session_id
WHERE sm.type = 'assistant' AND sm.time_created >= ${since_ms}
GROUP BY sm.session_id
ORDER BY tokens DESC
LIMIT 10;
SQL

DB_URI="file:${DB}?mode=ro"

totals=$(sqlite3 -readonly -json "$DB_URI" "$TOTAL_SQL")
agents=$(sqlite3 -readonly -json "$DB_URI" "$AGENT_SQL")
models=$(sqlite3 -readonly -json "$DB_URI" "$MODEL_SQL")
providers=$(sqlite3 -readonly -json "$DB_URI" "$PROVIDER_SQL")
sessions=$(sqlite3 -readonly -json "$DB_URI" "$SESSION_SQL")
[ -n "$agents" ] || agents='[]'
[ -n "$models" ] || models='[]'
[ -n "$providers" ] || providers='[]'
[ -n "$sessions" ] || sessions='[]'

# Optional: fetch real OpenRouter credit/cost from the OpenRouter API.
openrouter_cost="0"
openrouter_credit="0"
if [ -n "$openrouter_api_key" ] && command -v curl >/dev/null 2>&1; then
    # OpenRouter /credits returns GROSS credits purchased and total usage;
    # the remaining balance (what the dashboard shows) is the difference.
    or_credits=$(curl -s --max-time 10 \
        -H "Authorization: Bearer ${openrouter_api_key}" \
        "https://openrouter.ai/api/v1/credits" 2>/dev/null || true)
    openrouter_credit=$(printf '%s' "$or_credits" | jq -r '[((.data.total_credits // 0) - (.data.total_usage // 0)), 0] | max' 2>/dev/null || echo "0")
    openrouter_cost=$(printf '%s' "$or_credits" | jq -r '.data.total_usage // 0' 2>/dev/null || echo "0")
    # jq may output "null" -> coerce to 0
    openrouter_cost=$(printf '%s' "$openrouter_cost" | awk '{print ($1+0)}')
    openrouter_credit=$(printf '%s' "$openrouter_credit" | awk '{print ($1+0)}')
fi

jq -c -n \
    --arg period "$period" \
    --argjson since "$since_ms" \
    --argjson updated "$(date +%s)" \
    --argjson totals "$totals" \
    --argjson agents "$agents" \
    --argjson models "$models" \
    --argjson providers "$providers" \
    --argjson sessions "$sessions" \
    --argjson openrouterCost "$openrouter_cost" \
    --argjson openrouterCredit "$openrouter_credit" \
    '{
        period: $period,
        since: $since,
        updated: $updated,
        totals: ($totals[0] // {
            messages: 0, sessions: 0,
            tokensIn: 0, tokensOut: 0, tokensReasoning: 0,
            cacheRead: 0, cacheWrite: 0, tokens: 0, cost: 0
        }),
        agents: $agents,
        models: ($models | map(.model = (.model | fromjson))),
        providers: $providers,
        sessions: $sessions,
        openrouterCost: $openrouterCost,
        openrouterCredit: $openrouterCredit
    }'