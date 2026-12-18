# Activité 6 : Cloud local (Floci), Terraform et automatisation

## 22. Cloud local avec Floci

### Q106 – Installation de Floci

```bash
docker run -d --name floci -p 4566:4566 floci/floci
docker ps
```

![docker ps](../captures/activite06/capture-floci-docker-ps.png)

### Q107 – AWS CLI vers Floci (identifiants fictifs)

```bash
aws configure --profile floci
aws --profile floci --endpoint-url http://localhost:4566 sts get-caller-identity
```

![AWS CLI](../captures/activite06/capture-floci-aws-cli.png)

### Q108-109 – Bucket S3, envoi et récupération d'un fichier

![S3](../captures/activite06/capture-floci-s3.png)

### Q110 – File SQS

![SQS](../captures/activite06/capture-floci-sqs.png)

### Q111 – Table DynamoDB

![DynamoDB](../captures/activite06/capture-floci-dynamodb.png)

### Q112 – Lambda Node.js

La fonction (`index.js`) est zippée, créée avec `aws lambda create-function`, puis invoquée avec `aws lambda invoke`.

![Lambda](../captures/activite06/capture-floci-lambda.png)

### Q113 – Secrets Manager

![Secrets Manager](../captures/activite06/capture-floci-secrets.png)

### Q114 – API Express → Floci (SQS)

À chaque `POST /api/contact`, l'API valide les données (Zod), les enregistre dans PostgreSQL, puis envoie une notification dans une file SQS hébergée par Floci. L'envoi est optionnel : si `SQS_QUEUE_NAME` est absent ou si SQS est indisponible, la requête réussit quand même (un avertissement est journalisé).

```mermaid
flowchart LR
    C[Client / Formulaire Next.js] -->|POST /api/contact| A[API Express]
    A -->|INSERT| P[(PostgreSQL)]
    A -->|SendMessage| Q[[SQS contact-notifications<br/>Floci :4566]]
```

![API vers SQS](../captures/activite06/capture-api-sqs.png)

### Q115 – Floci dans Docker Compose

Le service `floci` est ajouté à `portfolio/docker-compose.yml`. Le socket Docker est monté pour permettre l'exécution des fonctions Lambda. L'API joint Floci via `http://floci:4566`.

![docker compose ps](../captures/activite06/capture-compose-floci.png)

### Q116 – Floci en service container dans GitHub Actions

Le job `api-test` démarre Floci comme service container (`floci/floci`, port 4566), crée la file SQS `contact-notifications`, puis exécute les tests Jest avec `AWS_ENDPOINT_URL=http://localhost:4566`. Un test d'intégration vérifie qu'un `POST /api/contact` dépose bien un message dans SQS, sans aucun compte AWS.

![CI avec Floci](../captures/activite06/capture-ci-floci.png)

### Q117 – Floci, LocalStack et AWS réel

| Critère | Floci | LocalStack | AWS réel |
|---|---|---|---|
| Licence | Open source | Édition communautaire limitée, services avancés payants | Service commercial |
| Services | Principaux services (S3, SQS, DynamoDB, Lambda, Secrets Manager) | Très large, surtout en version payante | Tous |
| Fidélité | Bonne pour les cas courants | Bonne à très bonne | Référence |
| Coût | Gratuit | Gratuit (communautaire) ou payant | À l'usage |
| Usage en CI | Simple : un conteneur, sans compte | Possible, compte ou licence parfois requis | Compte, secrets et coût |

## 23. Introduction à Terraform

### Q118 – Installation

```bash
terraform version
```

![terraform version](../captures/activite06/capture-terraform-version.png)

### Q119 – Premier projet

Le dossier `infra/` contient `providers.tf`, `main.tf`, `variables.tf` et `outputs.tf`, plus `backend.tf` (backend S3 dans Floci). Le provider AWS pointe vers les endpoints de Floci. Les identifiants ne sont pas écrits dans le code : ils viennent des variables d'environnement `AWS_ACCESS_KEY_ID` et `AWS_SECRET_ACCESS_KEY`.

### Q120 – init, fmt, validate, plan

```bash
terraform init
terraform fmt
terraform validate
terraform plan
```

![terraform plan](../captures/activite06/capture-terraform-plan.png)

### Q121 – Création des ressources (S3, SQS, DynamoDB)

```bash
terraform apply
```

![terraform apply](../captures/activite06/capture-terraform-apply.png)

### Q122 – Vérification avec AWS CLI

![vérification](../captures/activite06/capture-terraform-verif-aws.png)

### Q123 – Destruction

```bash
terraform destroy
```

![terraform destroy](../captures/activite06/capture-terraform-destroy.png)

## 24. Terraform avancé

### Q124-125 – Modules et environnements dev/staging/prod
À COMPLÉTER

### Q126 – Rôle du fichier State

Le fichier state (`terraform.tfstate`) est la mémoire de Terraform : il enregistre les ressources créées et leurs identifiants réels. Terraform le compare au code (`plan`) pour savoir quoi créer, modifier ou détruire. Il peut contenir des données sensibles : il n'est jamais versionné dans Git et se stocke dans un backend distant (S3) avec verrouillage pour empêcher deux exécutions simultanées.

### Q127-128 – Backend S3 dans Floci et verrouillage

![verrou du state](../captures/activite06/capture-terraform-lock.png)

### Q129 – Checkov dans le pipeline

Le job `iac-scan` de `.github/workflows/ci.yml` analyse le dossier `infra/` avec Checkov. Le premier scan a détecté plusieurs manques dans le module (versioning S3, public access block, chiffrement KMS, policy KMS, chiffrement SQS). Ils ont été corrigés, et les contrôles non pertinents pour un lab local ont été ignorés avec une justification (`#checkov:skip`). Le pipeline passe au vert.

![Checkov OK](../captures/activite06/capture-checkov-ok.png)

### Q130 – Mauvaise configuration volontaire

Une branche de test (jamais fusionnée) ajoute un `aws_s3_bucket_public_access_block` avec tous les blocages désactivés. Checkov détecte la faille (CKV_AWS_53 à 56) et le job `iac-scan` échoue.

![Checkov échec](../captures/activite06/capture-checkov-echec.png)

### Q131 – OpenTofu

La même infrastructure (module `infra/modules/app`) est déployée avec OpenTofu depuis `infra/opentofu`, avec un state séparé dans le backend S3 de Floci (`opentofu/terraform.tfstate`). Les fichiers `.tf` sont identiques : seule la commande change (`tofu` au lieu de `terraform`).

![tofu version](../captures/activite06/capture-tofu-version.png)
![tofu apply](../captures/activite06/capture-tofu-apply.png)

| Critère | Terraform | OpenTofu |
|---|---|---|
| Licence | BSL (source disponible) | MPL 2.0, open source (Linux Foundation) |
| Gouvernance | HashiCorp | Communauté |
| Compatibilité | Référence | Fork, mêmes fichiers `.tf` |
| Commande | `terraform` | `tofu` |

### Q132-133 – Terragrunt, Pulumi
À COMPLÉTER

## 25. Terraform + Ansible

### Q134-135 – Automatisation complète et reconstruction
À COMPLÉTER

## Q132-133 – Terragrunt, Pulumi

### Q132 – Terragrunt (factorisation DEV/STAGING/PROD)

Terragrunt factorise les configurations Terraform communes (provider, backend, variables) dans `root.hcl`, et chaque environnement (`dev`, `staging`, `prod`) ne contient qu'un `terragrunt.hcl` qui hérite de la racine.

Structure :

    infra/terragrunt/
    ├── root.hcl
    ├── dev/terragrunt.hcl
    ├── staging/terragrunt.hcl
    └── prod/terragrunt.hcl

Commandes utilisées :

    terragrunt --version
    cd infra/terragrunt/dev && terragrunt apply -auto-approve
    aws --endpoint-url http://localhost:4566 s3 ls | grep tg-

Résultat : 3 buckets créés dans Floci (`tg-dev-bucket`, `tg-staging-bucket`, `tg-prod-bucket`).

![Terragrunt version](captures/activite06/capture-terragrunt-version.png)
![Terragrunt apply](captures/activite06/capture-terragrunt-apply.png)

### Q133 – Pulumi

À COMPLETER (le code Pulumi + la capture ne sont pas encore dans `captures/activite06/`).
