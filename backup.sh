set -e
set -u
set -o pipefail
set -x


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

echo "Backup successful"
