#!/usr/bin/env bash
# Test manuel de l'API (serveur déjà lancé : swift run SwiftmarketServer)
set -euo pipefail
BASE="${BASE_URL:-http://localhost:8080}"

echo "== POST /users =="
USER_JSON="$(curl -sS -X POST "$BASE/users" \
  -H "Content-Type: application/json" \
  -d '{"username":"sascha","email":"sascha@example.com"}')"
echo "$USER_JSON"
USER_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])' <<<"$USER_JSON")"
echo "USER_ID=$USER_ID"

echo ""
echo "== POST /listings =="
LISTING_JSON="$(curl -sS -X POST "$BASE/listings" \
  -H "Content-Type: application/json" \
  -d "{\"title\":\"MacBook Pro\",\"description\":\"M3 chip\",\"price\":1999.99,\"category\":\"electronics\",\"sellerID\":\"$USER_ID\"}")"
echo "$LISTING_JSON"
LISTING_ID="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])' <<<"$LISTING_JSON")"
echo "LISTING_ID=$LISTING_ID"

echo ""
echo "== GET /listings =="
curl -sS "$BASE/listings" | python3 -m json.tool 2>/dev/null || curl -sS "$BASE/listings"

echo ""
echo "== DELETE /listings/$LISTING_ID (code HTTP en fin de ligne) =="
curl -sS -o /dev/null -w "%{http_code}\n" -X DELETE "$BASE/listings/$LISTING_ID"

echo ""
echo "Terminé."
