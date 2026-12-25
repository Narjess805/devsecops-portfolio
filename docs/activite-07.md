# Activité 7 — Kubernetes : déploiement, configuration, sécurité et NetworkPolicies

## 1. Installation de K3s et vérification du cluster

```bash
curl -sfL https://get.k3s.io | sh -
kubectl get nodes
kubectl get pods -A
```

![capture-k3s-nodes](../captures/activite07/capture-k3s-nodes.png)

## 2. Namespace et Pod Security Standards

`k8s/base.yaml` définit le namespace `devsecops` avec les labels `restricted` (enforce, warn, audit).

## 3. Deployments frontend et API

- `k8s/frontend.yaml` : Next.js, port 3000, `frontend-config`, securityContext non-root.
- `k8s/api.yaml` : Express, port 3001, `api-config`, `DATABASE_URL` via `portfolio-secret`, probes `/api/health`, ressources, securityContext, HPA `api-hpa` (1→3, CPU 70 %).

```bash
kubectl -n devsecops get pods
```

![capture-k8s-deployments](../captures/activite07/capture-k8s-deployments.png)
![capture-k8s-api-data](../captures/activite07/capture-k8s-api-data.png)

## 4. Services

- `api` : 3001
- `frontend` : 80 → 3000

```bash
kubectl -n devsecops get svc
```

![capture-k8s-services](../captures/activite07/capture-k8s-services.png)

## 5. ConfigMap, Secret et PostgreSQL

`k8s/configmap.yaml` : `api-config`, `frontend-config`, `postgres-init`.
`k8s/postgres.yaml` : PVC `postgres-pvc` (1Gi), PostgreSQL 16, Service `postgres`.

```bash
kubectl -n devsecops get configmap
kubectl -n devsecops get pvc
```

![capture-k8s-configmap](../captures/activite07/capture-k8s-configmap.png)
![capture-k8s-pvc](../captures/activite07/capture-k8s-pvc.png)

## 6. Ingress et HTTPS

`k8s/base.yaml` : Issuer auto-signé, Certificate `portfolio-cert` (`portfolio.local`), Ingress Traefik `/api` → api, `/` → frontend.

```bash
kubectl -n devsecops get certificate
```

![capture-k8s-ingress](../captures/activite07/capture-k8s-ingress.png)
![capture-k8s-https](../captures/activite07/capture-k8s-https.png)

## 7. Santé, ressources et HPA

Probes sur `/api/health`, requests/limits, HPA `api-hpa`.

```bash
kubectl -n devsecops describe pod -l app=api
kubectl -n devsecops get hpa
kubectl -n devsecops top pods
```

![capture-k8s-probes](../captures/activite07/capture-k8s-probes.png)
![capture-k8s-hpa](../captures/activite07/capture-k8s-hpa.png)

## 8. RBAC et Pod Security

`k8s/rbac.yaml` : ServiceAccount `portfolio-sa`, Role `portfolio-role`, RoleBinding `portfolio-binding`.

```bash
kubectl auth can-i --list --as=system:serviceaccount:devsecops:portfolio-sa -n devsecops
```

![capture-k8s-rbac](../captures/activite07/capture-k8s-rbac.png)
![capture-k8s-pss](../captures/activite07/capture-k8s-pss.png)

## 9. NetworkPolicies

`k8s/networkpolicy.yaml` : `default-deny`, `allow-dns`, `frontend-policy`, `api-policy`, `postgres-policy`.

Test : un Pod non autorisé ne peut pas joindre l'API.

![capture-k8s-netpol](../captures/activite07/capture-k8s-netpol.png)
## 10. Policy as Code — Kyverno et Gatekeeper

### Installation de Kyverno

```bash
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update
helm install kyverno kyverno/kyverno -n kyverno --create-namespace --wait
kubectl -n kyverno get pods
```

![capture-kyverno-install](../captures/activite07/capture-kyverno-install.png)

### Policies ValidatingPolicy (Kyverno v1.20 — CEL)

> ⚠️ Kyverno v1.20 a supprimé les anciennes `ClusterPolicy` (`kyverno.io/v1`). Les policies utilisent désormais `policies.kyverno.io/v1` avec des expressions CEL, limitées au namespace `devsecops` via `namespaceSelector`.

- `k8s/kyverno-disallow-latest.yaml` : interdit le tag `latest`.
- `k8s/kyverno-disallow-privileged.yaml` : interdit les conteneurs privilégiés.
- `k8s/kyverno-require-runasnonroot.yaml` : impose `runAsNonRoot: true`.
- `k8s/kyverno-require-resources.yaml` : impose `requests` et `limits` CPU/mémoire.

```bash
kubectl apply -f k8s/kyverno-disallow-latest.yaml \
              -f k8s/kyverno-disallow-privileged.yaml \
              -f k8s/kyverno-require-runasnonroot.yaml \
              -f k8s/kyverno-require-resources.yaml
kubectl get validatingpolicy
```

![capture-kyverno-policy-latest](../captures/activite07/capture-kyverno-policy-latest.png)
![capture-kyverno-all-policies](../captures/activite07/capture-kyverno-all-policies.png)

### Test d'un Deployment non conforme (refus attendu)

```bash
kubectl apply -f k8s/bad-deployment.yaml
```

Résultat :

```
Warning: would violate PodSecurity "restricted:latest": privileged ...
Error from server: admission webhook "vpol.validate.kyverno.svc-fail" denied the request:
  Policy disallow-latest-tag failed: Le tag 'latest' est interdit...
  Policy disallow-privileged-containers failed: Les conteneurs privilégiés sont interdits.
  Policy require-run-as-non-root failed: securityContext.runAsNonRoot doit être true.
  Policy require-resources failed: requests et limits CPU/mémoire sont obligatoires.
```

![capture-kyverno-refus](../captures/activite07/capture-kyverno-refus.png)

### OPA Gatekeeper et comparaison

```bash
helm repo add gatekeeper https://open-policy-agent.github.io/gatekeeper/charts
helm install gatekeeper gatekeeper/gatekeeper -n gatekeeper-system --create-namespace --wait
kubectl -n gatekeeper-system get pods
```

ConstraintTemplate `k8sdisallowedtags` (Rego) + Constraint `no-1-25-tag` :

```bash
kubectl apply -f k8s/gatekeeper-template.yaml
kubectl apply -f k8s/gatekeeper-constraint.yaml
kubectl get constraints
```

Test : `nginx:1.25` refusé par Gatekeeper.

```
Error from server (Forbidden): admission webhook "validation.gatekeeper.sh" denied the request:
[no-1-25-tag] Image 'nginx:1.25' utilise un tag interdit '1.25'
```

![capture-gatekeeper-install](../captures/activite07/capture-gatekeeper-install.png)
![capture-gatekeeper-constraint](../captures/activite07/capture-gatekeeper-constraint.png)
![capture-gatekeeper-refus](../captures/activite07/capture-gatekeeper-refus.png)

| Critère | Kyverno (ValidatingPolicy CEL) | OPA Gatekeeper |
|---|---|---|
| Langage | CEL (Common Expression Language) | Rego |
| API | `policies.kyverno.io/v1` | `constraints.gatekeeper.sh/v1beta1` |
| Cas d'usage | K8s uniquement | K8s + systèmes hors K8s |
| Debug | Messages CEL clairs | Rego complexe |

---

## 11. Gestion avancée des secrets

### Installation de Vault (mode dev)

```bash
helm repo add hashicorp https://helm.releases.hashicorp.com
helm repo update
helm install vault hashicorp/vault -n vault --create-namespace \
  --set "server.dev.enabled=true" --wait
kubectl -n vault exec -it vault-0 -- vault status
```

![capture-vault-install](../captures/activite07/capture-vault-install.png)

### Stockage d'un secret dans Vault

```bash
kubectl -n vault exec -it vault-0 -- sh -c '
  vault kv put secret/api \
    DATABASE_URL="postgres://postgres:postgres@postgres:5432/portfolio" \
    JWT_SECRET="demo-super-secret"
'
kubectl -n vault exec -it vault-0 -- vault kv get secret/api
```

![capture-vault-secret](../captures/activite07/capture-vault-secret.png)

### Installation d'External Secrets Operator

```bash
helm repo add external-secrets https://charts.external-secrets.io
helm install external-secrets external-secrets/external-secrets \
  -n external-secrets --create-namespace --wait
kubectl -n external-secrets get pods
```

![capture-eso-install](../captures/activite07/capture-eso-install.png)

### Synchronisation Vault → Secret Kubernetes

`k8s/eso-vault-secretstore.yaml` (apiVersion `external-secrets.io/v1`, requis pour ESO v3.x) :

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: vault-token
  namespace: devsecops
stringData:
  token: "root"
---
apiVersion: external-secrets.io/v1
kind: SecretStore
metadata:
  name: vault-backend
  namespace: devsecops
spec:
  provider:
    vault:
      server: "http://vault.vault.svc:8200"
      path: "secret"
      version: "v2"
      auth:
        tokenSecretRef:
          name: vault-token
          key: token
---
apiVersion: external-secrets.io/v1
kind: ExternalSecret
metadata:
  name: api-secret
  namespace: devsecops
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: vault-backend
    kind: SecretStore
  target:
    name: portfolio-secret
    creationPolicy: Owner
  data:
    - secretKey: DATABASE_URL
      remoteRef:
        key: api
        property: DATABASE_URL
    - secretKey: JWT_SECRET
      remoteRef:
        key: api
        property: JWT_SECRET
```

```bash
kubectl apply -f k8s/eso-vault-secretstore.yaml
kubectl -n devsecops get externalsecret
```

Résultat : `STATUS: SecretSynced`.

![capture-eso-vault-sync](../captures/activite07/capture-eso-vault-sync.png)

### Synchronisation Floci Secrets Manager

`k8s/eso-floci-secretstore.yaml` (provider AWS SecretsManager, endpoint `http://floci:4566`, apiVersion `external-secrets.io/v1`) :

```bash
kubectl apply -f k8s/eso-floci-secretstore.yaml
kubectl -n devsecops get externalsecret
```

![capture-eso-floci-sync](../captures/activite07/capture-eso-floci-sync.png)

### Sealed Secrets

```bash
helm repo add sealed-secrets https://bitnami.github.io/sealed-secrets
helm install sealed-secrets sealed-secrets/sealed-secrets -n kube-system
wget https://github.com/bitnami/sealed-secrets/releases/download/v0.27.0/kubeseal-0.27.0-linux-amd64.tar.gz
tar xf kubeseal-*.tar.gz kubeseal && sudo install -m 755 kubeseal /usr/local/bin/kubeseal

kubectl -n devsecops create secret generic demo-sealed \
  --from-literal=API_KEY="valeur-demo" \
  --dry-run=client -o yaml > /tmp/demo-sealed-plain.yaml

kubeseal --controller-name sealed-secrets --controller-namespace kube-system \
  --format yaml < /tmp/demo-sealed-plain.yaml > k8s/demo-sealed.yaml

kubectl apply -f k8s/demo-sealed.yaml
kubectl -n devsecops get sealedsecret
kubectl -n devsecops get secret demo-sealed
```

![capture-sealed-secret](../captures/activite07/capture-sealed-secret.png)

### Rotation d'un secret

```bash
kubectl -n vault exec -it vault-0 -- vault kv put secret/api \
  DATABASE_URL="postgres://postgres:postgres@postgres:5432/portfolio" \
  JWT_SECRET="rotated-secret-$(date +%s)"

kubectl -n devsecops annotate externalsecret api-secret \
  force-sync="$(date +%s)" --overwrite
sleep 10

kubectl -n devsecops get secret portfolio-secret \
  -o jsonpath='{.data.JWT_SECRET}' | base64 -d; echo

kubectl -n devsecops rollout restart deployment/api
kubectl -n devsecops rollout status deployment/api
```

![capture-rotation-secret](../captures/activite07/capture-rotation-secret.png)

| Solution | Stockage | Avantage | Inconvénient |
|---|---|---|---|
| Secret K8s | etcd (base64) | Simple, natif | Non chiffré, non versionnable |
| Vault + ESO | Vault | Chiffrement, audit, rotation | Complexité infra |
| Sealed Secrets | Git (chiffré) | Versionnable dans Git | Clé privée à sauvegarder |

---

## 12. Sécurité Kubernetes continue

### Installation de Trivy Operator

```bash
helm repo add aqua https://aquasecurity.github.io/helm-charts/
helm repo update
helm install trivy-operator aqua/trivy-operator -n trivy-system --create-namespace --wait
kubectl -n trivy-system get pods
```

![capture-trivy-install](../captures/activite07/capture-trivy-install.png)

### Analyse des vulnérabilités

```bash
kubectl get vulnerabilityreports -A
```

Résultat : 10 rapports générés (cert-manager, kube-system, kyverno, vault...).

```
NAMESPACE      NAME                                                              REPOSITORY                          TAG       SCANNER   AGE
cert-manager   replicaset-657cbc87b8                                             jetstack/cert-manager-cainjector    v1.14.4   Trivy     3h37m
cert-manager   replicaset-cert-manager-cbcb76964-cert-manager-controller         jetstack/cert-manager-controller    v1.14.4   Trivy     3h1m
kube-system    daemonset-svclb-traefik-9e819010-lb-tcp-80                        rancher/klipper-lb                  v0.4.17   Trivy     3h41m
kube-system    replicaset-metrics-server-778c4649b4-metrics-server               rancher/mirrored-metrics-server     v0.9.0    Trivy     101m
kube-system    replicaset-sealed-secrets-7f4c977cf6-controller                   bitnami/sealed-secrets-controller   0.41.2    Trivy     161m
kyverno        replicaset-kyverno-admission-controller-b5f755d76-kyverno-pre     kyverno/kyvernopre                  v1.20.0   Trivy     3h1m
kyverno        replicaset-kyverno-background-controller-fbf6dc4b9-controller     kyverno/background-controller       v1.20.0   Trivy     3h33m
kyverno        replicaset-kyverno-cleanup-controller-c9cc448b4-controller        kyverno/cleanup-controller          v1.20.0   Trivy     3h51m
vault          replicaset-vault-agent-injector-59dc496c8b-sidecar-injector       hashicorp/vault-k8s                 1.8.0     Trivy     3h41m
```

![capture-vulnerabilityreports](../captures/activite07/capture-vulnerabilityreports.png)

> ⚠️ Les images privées `ghcr.io/narjess805/devsecops-portfolio/*` ne sont pas scannées sans credentials de registry. Un Deployment de test `test-trivy` (`nginxinc/nginx-unprivileged:1.26-alpine`) a été déployé dans `devsecops` pour illustrer le scan d'une image publique.

### Analyse statique des manifests — Kubescape

```bash
curl -s https://raw.githubusercontent.com/kubescape/kubescape/master/install.sh | /bin/bash
export PATH="/home/Ubuntu/.kubescape/bin:$PATH"
kubescape scan framework nsa k8s/
```

Résultat : **score 85.50%**, 20 contrôles NSA (12 passed, 8 failed : 3 High, 7 Medium, 5 Low).

```
Framework scanned: NSA
Controls: 20 | Passed: 12 | Failed: 8 | Action Required: 0

Failed resources by severity:
  Critical: 0 | High: 3 | Medium: 7 | Low: 5

│ High   │ Privileged container                 │ 1 │ 5 │ 80% │
│ High   │ Ensure CPU limits are set            │ 1 │ 5 │ 80% │
│ High   │ Ensure memory limits are set         │ 1 │ 5 │ 80% │
│ Medium │ Non-root containers                  │ 2 │ 5 │ 60% │
│ Medium │ Allow privilege escalation           │ 1 │ 5 │ 80% │
│ Medium │ Automatic mapping of service account │ 3 │ 6 │ 50% │
│ Medium │ Linux hardening                      │ 1 │ 5 │ 80% │
│ Low    │ Immutable container filesystem       │ 5 │ 5 │  0% │
```

![capture-kubescape-scan](../captures/activite07/capture-kubescape-scan.png)

### Installation de Falco

```bash
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
helm install falco falcosecurity/falco -n falco --create-namespace \
  --set driver.kind=modern_ebpf \
  --set tty=true \
  --set falcoctl.artifact.install.enabled=false \
  --set falcoctl.artifact.follow.enabled=false \
  --set resources.requests.memory=128Mi \
  --set resources.limits.memory=512Mi \
  --wait
kubectl -n falco get pods
```

> ⚠️ Le driver `driver.kind=ebpf` (legacy) est supprimé dans les charts Falco ≥ 9. On utilise `modern_ebpf`.

![capture-falco-install](../captures/activite07/capture-falco-install.png)

### Déclenchement et observation des alertes Falco

**Terminal 1** — suivi filtré :

```bash
kubectl -n falco logs -f -l app.kubernetes.io/name=falco | grep --line-buffered "k8s_ns_name=devsecops"
```

**Terminal 2** — déclenchement des événements suspects :

```bash
kubectl -n devsecops exec -it deployment/api -- sh -c 'id; ls /etc'
kubectl -n devsecops exec -it deployment/api -- sh -c 'cat /etc/shadow || true'
kubectl -n devsecops exec -it deployment/api -- sh -c 'echo pwned > /tmp/test'
```

**Alertes générées :**

```
20:01:54.366192475: Notice A shell was spawned in a container with an attached terminal
  | evt_type=execve user=node user_uid=1000 process=sh
  | command=sh -c id; ls /etc
  | container_name=api
  | k8s_pod_name=api-7457f7974f-k5mrb
  | k8s_ns_name=devsecops

20:02:03.627486259: Notice A shell was spawned in a container with an attached terminal
  | command=sh -c cat /etc/shadow || true
  | container_name=api
  | k8s_ns_name=devsecops

20:02:12.598360900: Notice A shell was spawned in a container with an attached terminal
  | command=sh -c echo pwned > /tmp/test
  | container_name=api
  | k8s_ns_name=devsecops
```

> ⚠️ Dans Falco v0.40+, ce type d'événement est classé en `Notice`. Le contenu reste identique : Falco détecte les shells interactifs et commandes suspectes.

![capture-falco-alerte-shell](../captures/activite07/capture-falco-alerte-shell.png)
![capture-falco-alerte-shadow](../captures/activite07/capture-falco-alerte-shadow.png)
![capture-falco-alerte-write](../captures/activite07/capture-falco-alerte-write.png)
![capture-falco-recap](../captures/activite07/capture-falco-recap.png)

✅ Falco détecte en temps réel les comportements suspects (shell interactif, lecture de `/etc/shadow`, écriture dans `/tmp`) via les syscalls capturés par eBPF moderne.
