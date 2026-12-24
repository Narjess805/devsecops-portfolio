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
