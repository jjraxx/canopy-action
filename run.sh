#!/usr/bin/env bash
set -euo pipefail

# Overridable for testing against a local `wrangler dev` (see scripts/smoke.sh);
# every real user of this action just gets the live site.
BASE="${CANOPY_BASE_URL:-https://canopystack.dev}"
LAYER="${INPUT_LAYER:-site}"
URL="${INPUT_URL:-}"
FAIL_UNDER="${INPUT_FAIL_UNDER:-C}"
API_KEY="${INPUT_API_KEY:-}"
POST_SUMMARY="${INPUT_POST_SUMMARY:-true}"

if [[ -z "$URL" ]]; then
  echo "::error::Canopy action: 'url' input is required"
  exit 1
fi

case "$LAYER" in
  scan|seo|perf|a11y|links|email|dns|site|pages) ;;
  *)
    echo "::error::Canopy action: unknown layer '$LAYER' — expected one of scan, seo, perf, a11y, links, email, dns, site, pages."
    exit 1
    ;;
esac

# email, dns and site grade a bare domain; every other layer takes a full URL.
PARAM="url"
if [[ "$LAYER" == "email" || "$LAYER" == "dns" || "$LAYER" == "site" ]]; then
  PARAM="domain"
fi

urlencode() {
  printf '%s' "$1" | jq -sRr @uri
}

ENC_TARGET=$(urlencode "$URL")
ENC_BAR=$(urlencode "$FAIL_UNDER")

AUTH_ARGS=()
if [[ -n "$API_KEY" ]]; then
  AUTH_ARGS=(-H "Authorization: Bearer $API_KEY")
fi

GATE_ENDPOINT="$BASE/api/$LAYER?$PARAM=$ENC_TARGET&fail_under=$ENC_BAR&format=md"
STATUS=$(curl -s -w '%{http_code}' -o report.md "${AUTH_ARGS[@]+"${AUTH_ARGS[@]}"}" "$GATE_ENDPOINT")

if [[ "$POST_SUMMARY" == "true" && -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  cat report.md >> "$GITHUB_STEP_SUMMARY"
fi

# A separate, ungated JSON call so grade/score outputs are set even when the gate fails.
JSON_ENDPOINT="$BASE/api/$LAYER?$PARAM=$ENC_TARGET"
JSON=$(curl -s "${AUTH_ARGS[@]+"${AUTH_ARGS[@]}"}" "$JSON_ENDPOINT")
GRADE=$(jq -r '.grade // empty' <<<"$JSON" 2>/dev/null || true)
SCORE=$(jq -r '.score // empty' <<<"$JSON" 2>/dev/null || true)

{
  echo "grade=$GRADE"
  echo "score=$SCORE"
} >> "$GITHUB_OUTPUT"

echo "Canopy graded $URL as ${GRADE:-unknown} (${SCORE:-?}/100) on the $LAYER layer, gate: fail_under=$FAIL_UNDER"

if [[ "$STATUS" == "422" ]]; then
  echo "::error::Canopy gate failed — $URL scored below $FAIL_UNDER on the $LAYER check. See the report above."
  exit 1
elif [[ "$STATUS" != "200" ]]; then
  echo "::error::Canopy returned HTTP $STATUS for $GATE_ENDPOINT"
  cat report.md || true
  exit 1
fi
