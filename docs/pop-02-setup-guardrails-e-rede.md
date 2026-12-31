# POP 02: Setup, Guardrails e Rede Segura

**Fase:** Landing Zone & Hardening  
**Pilares:** Segurança, Privacidade e Compliance / Excelência Operacional  
**Objetivo:** Aplicar guardrails preventivos na Organização (*Organization Policies*), eliminar exposição de rede herdada (VPC `default` e SSH/RDP públicos), padronizar acesso administrativo via **Identity-Aware Proxy (IAP)** e configurar o bucket seguro para *Backend Remoto* do Terraform.

## 1. Pré-requisitos
- Ativar o *Grant* do perfil **Crítico / Emergência** no **Privileged Access Manager (PAM)** com justificativa obrigatória (nº do ticket).
- Confirmar se o projeto já possui IaC (Terraform/Pulumi) para evitar conflito de estado (*State Drift*).

## 2. Guardrails Preventivos (Organization Policies)
| Constraint | Efeito Prático |
| :--- | :--- |
| `constraints/compute.skipDefaultNetworkCreation` | Impede que novos projetos nasçam com a VPC `default` e regras abertas. |
| `constraints/storage.uniformBucketLevelAccess` | Exige controle de acesso uniforme (IAM) em todos os novos buckets. |
| `constraints/iam.disableServiceAccountKeyCreation` | Bloqueia criação de chaves JSON estáticas para Service Accounts. |

## 3. Padrão de Rede e Acesso (Zero Trust)
- **Remoção da VPC `default`:** Excluir as 4 regras padrão e a rede `default` em projetos sem workloads dependentes.
- **VPC Customizada:** Subnets criadas manualmente com `private-ip-google-access` habilitado.
- **VMs sem IP Público:** Provisionamento com `--no-address` e acesso SSH/RDP exclusivo via **IAP** (`35.235.240.0/20`).

## 4. Backend Remoto do Terraform
Bucket no Cloud Storage configurado com:
- `uniform-bucket-level-access` (acesso centralizado no IAM)
- `public-access-prevention` (bloqueio total de exposição pública)
- `versioning` (recuperação rápida em caso de corrupção ou exclusão do `tfstate`)

## 5. Validação Pós-Execução
- Auditoria de firewall retornando **zero** regras com `0.0.0.0/0` nas portas 22/3389.
- Teste de conexão SSH bem-sucedido via `gcloud compute ssh --tunnel-through-iap`.
- Revogação/encerramento do *Grant* no PAM após conclusão da atividade.
