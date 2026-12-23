# Activité 6 : Cloud local (Floci), Terraform et automatisation

## 22. Cloud local avec Floci

### Q106 – Installation de Floci
```bash
docker run -d --name floci -p 4566:4566 floci/floci
docker ps
```
[docker ps](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-floci-docker-ps.png)

### Q107 – AWS CLI vers Floci (identifiants fictifs)
```bash
aws configure --profile floci
aws --profile floci --endpoint-url http://localhost:4566 sts get-caller-identity
```
[AWS CLI](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-floci-aws-cli.png)

### Q108-109 – Bucket S3, envoi et récupération d'un fichier
[S3](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-floci-s3.png)

### Q110 – File SQS
[SQS](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-floci-sqs.png)

### Q111 – Table DynamoDB
[DynamoDB](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-floci-dynamodb.png)

### Q112 – Lambda Node.js
La fonction (`index.js`) est zippée, créée avec `aws lambda create-function`, puis invoquée avec `aws lambda invoke`.

[Lambda](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-floci-lambda.png)

### Q113 – Secrets Manager
[Secrets Manager](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-floci-secrets.png)

### Q114 – API Express → Floci (SQS)
À chaque `POST /api/contact`, l'API valide les données (Zod), les enregistre dans PostgreSQL, puis envoie une notification dans une file SQS hébergée par Floci. L'envoi est optionnel : si `SQS_QUEUE_NAME` est absent ou si SQS est indisponible, la requête réussit quand même (un avertissement est journalisé).

```mermaid
flowchart LR
    C["Client / Formulaire Next.js"] -->|"POST /api/contact"| A["API Express"]
    A -->|INSERT| P[("PostgreSQL")]
    A -->|SendMessage| Q[["SQS contact-notifications<br/>Floci :4566"]]
```
[API vers SQS](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-api-sqs.png)

### Q115 – Floci dans Docker Compose
Le service `floci` est ajouté à `portfolio/docker-compose.yml`. Le socket Docker est monté pour permettre l'exécution des fonctions Lambda. L'API joint Floci via `http://floci:4566`.

[docker compose ps](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-compose-floci.png)

### Q116 – Floci en service container dans GitHub Actions
Le job `api-test` démarre Floci comme service container (`floci/floci`, port 4566), crée la file SQS `contact-notifications`, puis exécute les tests Jest avec `AWS_ENDPOINT_URL=http://localhost:4566`. Un test d'intégration vérifie qu'un `POST /api/contact` dépose bien un message dans SQS, sans aucun compte AWS.

[CI avec Floci](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-ci-floci.png)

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
[terraform version](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terraform-version.png)

### Q119 – Premier projet
Le dossier `infra/` contient `providers.tf`, `main.tf`, `variables.tf` et `outputs.tf`, plus `backend.tf` (backend S3 dans Floci). Le provider AWS pointe vers les endpoints de Floci. Les identifiants ne sont pas écrits dans le code : ils viennent des variables d'environnement `AWS_ACCESS_KEY_ID` et `AWS_SECRET_ACCESS_KEY`.

### Q120 – init, fmt, validate, plan
```bash
terraform init
terraform fmt
terraform validate
terraform plan
```
[terraform plan](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terraform-plan.png)

### Q121 – Création des ressources (S3, SQS, DynamoDB)
```bash
terraform apply
```
[terraform apply](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terraform-apply.png)

### Q122 – Vérification avec AWS CLI
[vérification](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terraform-verif-aws.png)

### Q123 – Destruction
```bash
terraform destroy
```
[terraform destroy](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terraform-destroy.png)

## 24. Terraform avancé

### Q124-125 – Modules et environnements dev/staging/prod
Le module `infra/modules/app` crée un bucket S3 (versionné, chiffré, sans accès public), une file SQS, une table DynamoDB et une clé KMS. Ses variables sont `project`, `environment` et `enable_pitr`.

Chaque environnement (`infra/envs/dev`, `staging`, `prod`) appelle ce module avec son propre state (`<env>/terraform.tfstate`). Les ressources sont nommées `portfolio-<env>-…`, et la restauration à un instant donné (PITR) n'est activée qu'en prod.

```bash
export AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test AWS_DEFAULT_REGION=us-east-1
aws --endpoint-url http://localhost:4566 s3 mb s3://mon-bucket-terraform   # bucket du state
cd infra/envs/dev      # puis staging, prod
terraform init
terraform apply
aws --endpoint-url http://localhost:4566 s3 ls
aws --endpoint-url http://localhost:4566 sqs list-queues
aws --endpoint-url http://localhost:4566 dynamodb list-tables
```
[environnements](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terraform-envs.png) [environnement dev](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terraform-dev.png)

### Q126 – Rôle du fichier State
Le fichier state (`terraform.tfstate`) est la mémoire de Terraform : il enregistre les ressources créées et leurs identifiants réels. Terraform le compare au code (`plan`) pour savoir quoi créer, modifier ou détruire. Il peut contenir des données sensibles : il n'est jamais versionné dans Git et se stocke dans un backend distant (S3) avec verrouillage pour empêcher deux exécutions simultanées.

### Q127-128 – Backend S3 dans Floci et verrouillage
[verrou du state](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terraform-lock.png)

### Q129 – Checkov dans le pipeline
Le job `iac-scan` de `.github/workflows/ci.yml` analyse le dossier `infra/` avec Checkov. Le premier scan a détecté plusieurs manques dans le module (versioning S3, public access block, chiffrement KMS, policy KMS, chiffrement SQS). Ils ont été corrigés, et les contrôles non pertinents pour un lab local ont été ignorés avec une justification (`#checkov:skip`). Le pipeline passe au vert.

[Checkov OK](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-checkov-ok.png)

### Q130 – Mauvaise configuration volontaire
Une branche de test (jamais fusionnée) ajoute un `aws_s3_bucket_public_access_block` avec tous les blocages désactivés. Checkov détecte la faille (CKV_AWS_53 à 56) et le job `iac-scan` échoue.

[Checkov échec](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-checkov-echec.png)

### Q131 – OpenTofu
La même infrastructure (module `infra/modules/app`) est déployée avec OpenTofu depuis `infra/opentofu`, avec un state séparé dans le backend S3 de Floci (`opentofu/terraform.tfstate`). Les fichiers `.tf` sont identiques : seule la commande change (`tofu` au lieu de `terraform`).

[tofu version](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-tofu-version.png) [tofu apply](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-tofu-apply.png)

### Q132 – Terragrunt (factorisation DEV/STAGING/PROD)
Terragrunt factorise les configurations Terraform communes (provider, backend, variables) dans `root.hcl`, et chaque environnement (dev, staging, prod) ne contient qu'un `terragrunt.hcl` qui hérite de la racine.

```
infra/terragrunt/
├── root.hcl
├── dev/terragrunt.hcl
├── staging/terragrunt.hcl
└── prod/terragrunt.hcl
```
```bash
terragrunt --version
cd infra/terragrunt/dev && terragrunt apply -auto-approve
aws --endpoint-url http://localhost:4566 s3 ls | grep tg-
```
Résultat : 3 buckets créés dans Floci (`tg-dev-bucket`, `tg-staging-bucket`, `tg-prod-bucket`).

[Terragrunt version](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terragrunt-version.png) [Terragrunt apply](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-terragrunt-apply.png)

### Q133 – Pulumi
Le programme `infra/pulumi/__main__.py` (Python) crée le bucket `pulumi-dev-bucket` dans Floci, avec la stack `dev`.

```bash
export AWS_ENDPOINT_URL=http://localhost:4566 AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test
cd infra/pulumi
pulumi stack select dev
pulumi up --refresh
aws --endpoint-url http://localhost:4566 s3 ls
```

| Critère | Terraform | OpenTofu | Pulumi |
|---|---|---|---|
| Langage | HCL | HCL | Python, TypeScript, Go, C#… |
| Licence | BSL 1.1 (source disponible) | MPL 2.0 | Apache 2.0 |
| Atout | Référence, grand écosystème | Fork open source (Linux Foundation) | Boucles, fonctions et tests d'un vrai langage |

[pulumi apply](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-pulumi-apply.png)

## 25. Terraform + Ansible

### Q134 – Automatisation complète
Terraform crée une instance EC2 dans Floci (`infra/lab/main.tf`), puis Ansible y installe Docker et lance nginx (`infra/lab/playbook.yml`). K3s n'a pas été retenu : Docker suffit pour cet objectif.

```mermaid
flowchart LR
    S["deploy.sh"] --> T["Terraform"]
    T --> F["Floci :4566"]
    F --> E["Instance EC2 : conteneur Ubuntu"]
    S -->|"bootstrap-ssh.sh"| E
    S --> A["Ansible"]
    A -->|SSH| E
    E --> D["Docker"]
    D --> N["nginx :80"]
```

Sur mon réseau, l'installation d'OpenSSH dépasse le délai de 180 s de Floci. Le script `bootstrap-ssh.sh` attend donc la fin d'`apt-get`, puis démarre `sshd` avant de lancer Ansible.

Résultat : `ok=9 changed=7 unreachable=0 failed=0`, et le conteneur `nginx` répond dans l'instance.

[résultat Ansible](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-ansible.png)

### Q135 – Destruction et reconstruction
| Commande | Rôle |
|---|---|
| `./infra/lab/destroy.sh` | Supprime le bucket Pulumi, le serveur, dev/staging/prod et Floci (PostgreSQL est conservé) |
| `./infra/lab/deploy.sh` | Reconstruit tout |
| `./infra/lab/rebuild.sh` | Détruit, reconstruit et chronomètre |

Les déploiements Terragrunt et OpenTofu sont des variantes du même module : ils ne sont pas relancés par ces scripts.

**Temps de reconstruction mesuré :** 6 min 27 s (`./infra/lab/rebuild.sh`, chronométré après la destruction).

[reconstruction](https://github.com/Narjess805/devsecops-portfolio/blob/main/captures/activite06/capture-rebuild.png)
...
### Q135 – Destruction et reconstruction
...
[reconstruction](…capture-rebuild.png)
