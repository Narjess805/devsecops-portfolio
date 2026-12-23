#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
start_floci

cd "$ROOT/infra/pulumi"
pulumi login --local
pulumi stack select dev
pulumi destroy --yes --refresh

mkdir -p "$LAB/.ssh"
[ -f "$LAB/.ssh/id_ed25519.pub" ] || ssh-keygen -q -t ed25519 -N "" -f "$LAB/.ssh/id_ed25519"
terraform -chdir="$LAB" init -input=false -plugin-dir="$PLUGINS"
terraform -chdir="$LAB" destroy -auto-approve -input=false

for e in prod staging dev; do
  terraform -chdir="$ROOT/infra/envs/$e" init -input=false -reconfigure
  terraform -chdir="$ROOT/infra/envs/$e" destroy -auto-approve -input=false
done

"${COMPOSE[@]}" rm -sf floci
rm -rf "$LAB/.ssh" "$LAB/inventory.ini"
echo "Infrastructure supprimée."
