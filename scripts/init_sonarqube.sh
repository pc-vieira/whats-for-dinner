#!/bin/bash
set -e

# Ensure we are in the project root
cd "$(dirname "$0")/.."

echo "Waiting for SonarQube to become operational..."
while ! curl -s http://127.0.0.1:9000/api/system/status | grep -q '"status":"UP"'; do
  echo "Still waiting..."
  sleep 5
done

echo "SonarQube is UP!"
echo "TIP: If you encounter issues, try 'docker compose down -v' and restart."

# 1. Change the default password (only works on a fresh install for a teammate)
echo "Attempting to configure default admin password (admin -> !1!1ADMINadmin)..."
curl -s -u admin:admin -X POST "http://127.0.0.1:9000/api/users/change_password?login=admin&previousPassword=admin&password=!1!1ADMINadmin" > /dev/null || true

# 2. Generate an analysis token
# We try both the default changed password (admin123) and the common project password (!1!1ADMINadmin)
echo "Generating analysis token..."
TOKEN=""
PASSWORDS=("!1!1ADMINadmin" "admin123" "admin")

for PASS in "${PASSWORDS[@]}"; do
  RESPONSE=$(curl -s -u admin:"$PASS" -X POST "http://127.0.0.1:9000/api/user_tokens/generate?name=local-dev-token-$(date +%s)")
  TOKEN=$(echo $RESPONSE | grep -o '"token":"[^"]*' | cut -d'"' -f4)
  if [ -n "$TOKEN" ]; then
    echo "Successfully authenticated with password: ${PASS:0:1}***"
    break
  fi
done

if [ -n "$TOKEN" ]; then
  echo "SONAR_TOKEN=$TOKEN" > .env.sonar
  echo "✅ Setup complete! Token saved to .env.sonar"
  echo "You can now run ./scripts/sonar_analyze.sh"
else
  echo "❌ Failed to generate token."
  echo "Last attempted response from server: $RESPONSE"
  echo ""
  echo "Possible causes:"
  echo "1. The admin password was changed to something other than '!1!1ADMINadmin' or 'admin123'."
  echo "2. SonarQube is still initializing its database/indices (wait a minute and try again)."
  echo "3. The disk space is too low, causing SonarQube to go into read-only mode."
  echo ""
  echo "Current known passwords tried: !1!1ADMINadmin, admin123, admin"
fi
