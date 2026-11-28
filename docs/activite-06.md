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
À COMPLÉTER

### Q113 – Secrets Manager
À COMPLÉTER

### Q114 – API Express → Floci (SQS / S3)
À COMPLÉTER (schéma + capture)

### Q115 – Floci dans Docker Compose
À COMPLÉTER

### Q116 – Floci en service container dans GitHub Actions
À COMPLÉTER

### Q117 – Floci, LocalStack et AWS réel
À COMPLÉTER (licence, services, fidélité, coût, usage en CI)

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
À COMPLÉTER

### Q127-128 – Backend S3 dans Floci et verrouillage

![verrou du state](../captures/activite06/capture-terraform-lock.png)

### Q129-130 – Checkov / Trivy IaC dans le pipeline
À COMPLÉTER

### Q131-133 – OpenTofu, Terragrunt, Pulumi
À COMPLÉTER

## 25. Terraform + Ansible

### Q134-135 – Automatisation complète et reconstruction
À COMPLÉTER
