#!/bin/bash

# OpenRouter Chat Completions API Client
# Usage: ./call-openrouter.sh <path-to-messages.json>
# Environment variable required: OPENROUTER_API_KEY

set -e

# Configuration (hardcoded)
API_URL="https://openrouter.ai/api/v1/chat/completions"
MODEL="openrouter/free"
MAX_TOKENS=150
TEMPERATURE=0.7

# Load .env from script directory if present and export variables.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  if ! source "$ENV_FILE"; then
    set +a
    echo "❌ Error: Failed to load .env file: $ENV_FILE"
    echo "   Check for malformed lines or wrapped values."
    exit 1
  fi
  set +a
fi

# Validate environment variable
if [[ -z "$OPENROUTER_API_KEY" ]]; then
  echo "❌ Error: OPENROUTER_API_KEY environment variable not set"
  echo "   Please export OPENROUTER_API_KEY before running this script"
  exit 1
fi

# Validate arguments
if [[ $# -eq 0 ]]; then
  echo "❌ Error: Missing required argument"
  echo "   Usage: $0 <path-to-messages.json>"
  echo "   Example: $0 messages.json"
  exit 1
fi

MESSAGES_FILE="$1"

# Validate file exists
if [[ ! -f "$MESSAGES_FILE" ]]; then
  echo "❌ Error: Messages file not found: $MESSAGES_FILE"
  exit 1
fi

# Validate JSON file is valid
if ! jq empty "$MESSAGES_FILE" 2>/dev/null; then
  echo "❌ Error: Messages file contains invalid JSON: $MESSAGES_FILE"
  exit 1
fi

# Read messages from file
MESSAGES=$(cat "$MESSAGES_FILE")

# Construct request payload
PAYLOAD=$(cat <<EOF
{
  "messages": $MESSAGES,
  "model": "$MODEL",
  "max_tokens": $MAX_TOKENS,
  "temperature": $TEMPERATURE
}
EOF
)

# Make API request
echo "🔄 Sending request to OpenRouter..."
echo ""

RESPONSE=$(curl -s -X POST "$API_URL" \
  -H "Authorization: Bearer $OPENROUTER_API_KEY" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")

# Check for curl errors
if [[ -z "$RESPONSE" ]]; then
  echo "❌ Error: Empty response from API"
  exit 1
fi

# Pretty-print response
echo "📨 Response:"
echo "$RESPONSE" | jq '.' 2>/dev/null || echo "$RESPONSE"

# Check for API errors in response
if echo "$RESPONSE" | jq -e '.error' >/dev/null 2>&1; then
  echo ""
  echo "❌ API Error: $(echo "$RESPONSE" | jq -r '.error.message')"
  exit 1
fi

echo ""
echo "✅ Request completed successfully"
