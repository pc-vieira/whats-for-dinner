#!/bin/bash
set -e

echo "Waiting for SonarQube to become operational..."
while ! curl -s http://127.0.0.1:9000/api/system/status | grep -q '"status":"UP"'; do
  echo "Still waiting..."
  sleep 5
done

echo "SonarQube is UP!"
echo "TIP: If you encounter issues, try 'docker compose down -v' and restart."

# 1. Change the default password (only works on a fresh install for a teammate)
echo "Configuring default admin password..."
curl -s -u admin:admin -X POST "http://127.0.0.1:9000/api/users/change_password?login=admin&previousPassword=admin&password=admin123" > /dev/null || true

# 2. Generate an analysis token
# Note: if someone changed the password manually, this will fail. For your specific machine, you may need to adjust the credentials.
echo "Generating analysis token..."
RESPONSE=$(curl -s -u admin:admin123 -X POST "http://127.0.0.1:9000/api/user_tokens/generate?name=local-dev-token-$(date +%s)")
TOKEN=$(echo $RESPONSE | grep -o '"token":"[^"]*' | cut -d'"' -f4)

if [ -n "$TOKEN" ]; then
  echo "SONAR_TOKEN=$TOKEN" > .env.sonar
  echo "✅ Setup complete! Token saved to .env.sonar"
  echo "You can now run ./scripts/sonar_analyze.sh"
else
  echo "❌ Failed to generate token. Response from server: $RESPONSE"
  echo "If you manually changed the password, please generate a token in the UI or update this script."
fi
