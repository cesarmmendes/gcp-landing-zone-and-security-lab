#!/usr/bin/env bash
set -euo pipefail

# Substitua pelos valores reais do ambiente
ORG_ID="${1:-<ORG_ID>}"
PROJECT_ID="${2:-<PROJECT_ID>}"
VPC_NAME="${3:-vpc-producao}"
TF_STATE_BUCKET="tfstate-${PROJECT_ID}"

echo "1. Aplicando Organization Policies na Organização: ${ORG_ID}..."
gcloud resource-manager org-policies enable-enforce \
  compute.skipDefaultNetworkCreation \
  --organization="${ORG_ID}"

gcloud resource-manager org-policies enable-enforce \
  storage.uniformBucketLevelAccess \
  --organization="${ORG_ID}"

gcloud resource-manager org-policies enable-enforce \
  iam.disableServiceAccountKeyCreation \
  --organization="${ORG_ID}"

echo "2. Habilitando APIs e criando VPC customizada no projeto: ${PROJECT_ID}..."
gcloud services enable compute.googleapis.com iap.googleapis.com storage.googleapis.com \
  --project="${PROJECT_ID}"

gcloud compute networks create "${VPC_NAME}" \
  --project="${PROJECT_ID}" \
  --subnet-mode=custom

gcloud compute networks subnets create subnet-prod-us \
  --project="${PROJECT_ID}" \
  --network="${VPC_NAME}" \
  --region=us-central1 \
  --range=10.10.0.0/24 \
  --enable-private-ip-google-access

echo "3. Configurando regra de firewall SSH/RDP apenas via IAP..."
gcloud compute firewall-rules create allow-iap-ssh-rdp \
  --project="${PROJECT_ID}" \
  --network="${VPC_NAME}" \
  --direction=INGRESS \
  --action=ALLOW \
  --rules=tcp:22,tcp:3389 \
  --source-ranges=35.235.240.0/20 \
  --target-tags=allow-iap \
  --description="Acesso administrativo seguro apenas via Identity-Aware Proxy (IAP)"

echo "4. Criando bucket seguro para Backend Remoto do Terraform..."
gcloud storage buckets create "gs://${TF_STATE_BUCKET}" \
  --project="${PROJECT_ID}" \
  --location=us-central1 \
  --uniform-bucket-level-access \
  --public-access-prevention

gcloud storage buckets update "gs://${TF_STATE_BUCKET}" --versioning

echo "Hardening concluído! Lembre-se de remover a VPC default (se existir) e encerrar o Grant no PAM."
