set -e
set -u
set -o pipefail
set -x


exec > /var/log/backup_rprox.log 2>&1

WEBHOOK_URL=$(cat backup_discord_webhook_url)

send_message() {
        local timestamp=$(date +'%Y-%m-%dT%H:%M:%S.%3N%:z')

        local response=$(curl -s -w "\n%{http_code}" -H "Content-Type: application/json" -X POST -d "{\"content\": \"[$timestamp] $1\"}" $WEBHOOK_URL)
        local body=$(echo "$response" | sed '$d')
        local status=$(echo "$response" | tail -n1)

        if [ "$status" -ne 204 ]; then
                curl -s -H "Content-Type: application/json" -X POST -d "{\"content\": \"Error trying to send message\"}" $WEBHOOK_URL
                exit 1
        fi
}

send_message "Starting rprox backup..."

date=$(date +"%Y-%m-%d")

cd tst
docker compose stop
cd ..

tar -czvf ${date}.tar.gz -C tst data letsencrypt

cd tst
docker compose start
cd ..

SAS_TOKEN=$(cat sas_token_url)

storage_account_name="scnbackups"
container_name="rprox-backup"

url="https://${storage_account_name}.blob.core.windows.net/${container_name}/${date}.tar.gz?${SAS_TOKEN}"

curl -f -X PUT -T ${date}.tar.gz "${url}" \
  -H "x-ms-blob-type: BlockBlob" \
  -H "Content-Type: application/octet-stream"

rm ${date}.tar.gz

send_message "rprox backup succeeded"

