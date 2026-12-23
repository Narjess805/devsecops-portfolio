ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
LAB="$ROOT/infra/lab"
export AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL=http://localhost:4566
aws() { command aws --endpoint-url "$AWS_ENDPOINT_URL" "$@"; }
COMPOSE=(docker compose -f "$ROOT/portfolio/docker-compose.yml")
PLUGINS="$ROOT/infra/envs/dev/.terraform/providers"
if [ -z "${PULUMI_CONFIG_PASSPHRASE+x}" ]; then
  read -rsp "Phrase secrète Pulumi : " PULUMI_CONFIG_PASSPHRASE; echo
  export PULUMI_CONFIG_PASSPHRASE
fi
start_floci() {
  "${COMPOSE[@]}" up -d floci
  until curl -s -o /dev/null "$AWS_ENDPOINT_URL"; do sleep 1; done
  aws s3api head-bucket --bucket mon-bucket-terraform 2>/dev/null || aws s3 mb s3://mon-bucket-terraform
}
