#!/usr/bin/env bash
set -euo pipefail

# Substitua pelos valores reais do ambiente
ORG_ID="${1:-<ORG_ID>}"
DOMINIO_MS="${2:-cliente-exemplo.com}"
DATA_COLETA=$(date +%Y-%m-%d)
OUTPUT_DIR="discovery_${DATA_COLETA}"

mkdir -p "$OUTPUT_DIR"

echo "Iniciando coleta de baseline na Organização: ${ORG_ID}..."

# 1. Hierarquia de Pastas e Projetos
gcloud asset search-all-resources \
  --scope="organizations/${ORG_ID}" \
  --asset-types="cloudresourcemanager.googleapis.com/Project,cloudresourcemanager.googleapis.com/Folder" \
  --format="csv(name,displayName,parentFullResourceName,state)" > "${OUTPUT_DIR}/01_hierarquia_projetos.csv"

# 2. Inventário geral de recursos
gcloud asset search-all-resources \
  --scope="organizations/${ORG_ID}" \
  --format="csv(assetType,project,location,displayName,name)" > "${OUTPUT_DIR}/02_inventario_geral_recursos.csv"

# 3. Resumo quantitativo por tipo de serviço
gcloud asset search-all-resources \
  --scope="organizations/${ORG_ID}" \
  --format="value(assetType)" | sort | uniq -c | sort -nr > "${OUTPUT_DIR}/03_resumo_servicos_ativos.txt"

# 4. Auditoria de IAM Crítico (Owner, Editor ou Admin)
gcloud asset search-all-iam-policies \
  --scope="organizations/${ORG_ID}" \
  --query="policy:roles/owner OR policy:roles/editor OR policy:Admin" \
  --format="csv(resource,policy.bindings.role,policy.bindings.members)" > "${OUTPUT_DIR}/04_auditoria_iam_critico.csv"

# 5. Inventário de acessos do domínio (para migração PAM)
gcloud asset search-all-iam-policies \
  --scope="organizations/${ORG_ID}" \
  --query="policy:${DOMINIO_MS}" \
  --format="table(resource, policy.bindings.role, policy.bindings.members)" > "${OUTPUT_DIR}/05_inventario_acessos_dominio.txt"

echo "Coleta concluída! Arquivos salvos em ./${OUTPUT_DIR}"
