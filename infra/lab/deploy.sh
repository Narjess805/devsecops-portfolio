#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
start_floci

for e in dev staging prod; do
  terraform -chdir="$ROOT/infra/envs/$e" init -input=false -reconfigure
  terraform -chdir="$ROOT/infra/envs/$e" apply -auto-approve -input=false
done

mkdir -p "$LAB/.ssh"
[ -f "$LAB/.ssh/id_ed25519" ] || ssh-keygen -q -t ed25519 -N "" -f "$LAB/.ssh/id_ed25519"
terraform -chdir="$LAB" init -input=false -plugin-dir="$PLUGINS"
terraform -chdir="$LAB" apply -auto-approve -input=false
ID=$(terraform -chdir="$LAB" output -raw instance_id)
docker exec -i "floci-aws-ec2-$ID" sh < "$LAB/bootstrap-ssh.sh"

CID=$(docker ps -q --filter "name=$ID" | head -n1)
PORT=""
[ -n "$CID" ] && PORT=$(docker port "$CID" 22/tcp 2>/dev/null | head -n1 | awk -F: '{print $NF}')
PORT=${PORT:-${SSH_PORT:-2200}}
SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR"
ok=0
for i in $(seq 60); do
  if ssh $SSH_OPTS -o ConnectTimeout=3 -i "$LAB/.ssh/id_ed25519" -p "$PORT" root@127.0.0.1 true; then ok=1; break; fi
  sleep 3
done
[ "$ok" = 1 ] || { echo "SSH injoignable sur le port $PORT"; exit 1; }

cat > "$LAB/inventory.ini" <<INV
[servers]
tp-server ansible_host=127.0.0.1 ansible_port=$PORT ansible_user=root ansible_ssh_private_key_file="$LAB/.ssh/id_ed25519" ansible_ssh_common_args='$SSH_OPTS'
INV
ansible-playbook -i "$LAB/inventory.ini" "$LAB/playbook.yml"

cd "$ROOT/infra/pulumi"
pulumi login --local
pulumi stack select dev
pulumi up --yes --refresh
