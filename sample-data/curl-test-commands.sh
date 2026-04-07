#!/usr/bin/env bash
# ============================================================================
# Midnight Molar - Emergency Dental Triage Webhook Test Script
# ============================================================================
#
# Usage:
#   ./curl-test-commands.sh              Run all tests against the default URL
#   ./curl-test-commands.sh <url>        Run all tests against a custom URL
#
# Prerequisites:
#   - curl and jq installed
#   - n8n webhook endpoint running and accepting POST requests
#
# The script sends sample payloads to the emergency-intake webhook and prints
# the response from each request. Pain level >= 8 should trigger a high
# priority alert; pain level < 8 should not.
# ============================================================================

set -euo pipefail

WEBHOOK_URL="${1:-http://localhost:5678/webhook/emergency-intake}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "============================================"
echo "Midnight Molar - Webhook Integration Tests"
echo "Target: ${WEBHOOK_URL}"
echo "============================================"
echo ""

# --------------------------------------------------------------------------
# Test 1: High priority payload (painLevel 9 — should trigger alert)
# --------------------------------------------------------------------------
echo "--- Test 1: High Priority Payload (painLevel 9) ---"
curl -s -w "\nHTTP Status: %{http_code}\n" \
  -X POST "${WEBHOOK_URL}" \
  -H "Content-Type: application/json" \
  -d @"${SCRIPT_DIR}/high-priority-payload.json"
echo ""

# --------------------------------------------------------------------------
# Test 2: Low priority payload (painLevel 4 — should NOT trigger alert)
# --------------------------------------------------------------------------
echo "--- Test 2: Low Priority Payload (painLevel 4) ---"
curl -s -w "\nHTTP Status: %{http_code}\n" \
  -X POST "${WEBHOOK_URL}" \
  -H "Content-Type: application/json" \
  -d @"${SCRIPT_DIR}/low-priority-payload.json"
echo ""

# --------------------------------------------------------------------------
# Test 3: Batch payloads — send each entry from test-payloads-batch.json
# --------------------------------------------------------------------------
echo "--- Test 3: Batch Payloads (5 cases) ---"

BATCH_FILE="${SCRIPT_DIR}/test-payloads-batch.json"
TOTAL=$(jq '. | length' "${BATCH_FILE}")

for i in $(seq 0 $((TOTAL - 1))); do
  PAYLOAD=$(jq ".[$i]" "${BATCH_FILE}")
  PATIENT=$(echo "${PAYLOAD}" | jq -r '.patientName')
  PAIN=$(echo "${PAYLOAD}" | jq -r '.painLevel')

  echo ""
  echo "  Sending case $((i + 1))/${TOTAL}: ${PATIENT} (painLevel ${PAIN})"
  curl -s -w "\n  HTTP Status: %{http_code}\n" \
    -X POST "${WEBHOOK_URL}" \
    -H "Content-Type: application/json" \
    -d "${PAYLOAD}"
done

echo ""
echo "============================================"
echo "All tests complete."
echo "============================================"
