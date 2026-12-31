# GCP Security Discovery, PAM & IaC Remediation Lab

Estudo de caso prático simulando o onboarding, auditoria de segurança (Discovery) e remediação via **Infrastructure as Code (Terraform)** de um cliente fictício (**VarejoApex Ltda.**) no Google Cloud Platform, seguindo o **Google Cloud Architecture Framework**.

## Objetivos
- Governança de acesso **Zero Standing Privilege / Just-in-Time** via **Privileged Access Manager (PAM)**.
- Automação de inventário e auditoria IAM com **Cloud Asset Inventory (`gcloud` CLI)**.
- Remediação de falhas de rede, IAM e FinOps com **Terraform**.

## Estrutura do Repositório
- `terraform/02-remediado-well-architected/`: Infraestrutura corrigida com acesso privado via IAP, Menor Privilégio no bucket, Labels de custo e política de *Lifecycle* (30/90 dias).
- `scripts/discovery-baseline.sh`: Script automatizado para coleta de ativos e permissões críticas (POP 01).
- `scripts/hardening-pop02.sh`: Automação de *Organization Policies*, VPC customizada, firewall IAP e bucket de `tfstate` (POP 02).
- `docs/pop-01-discovery-e-pam.md`: Procedimento operacional padrão de Discovery, adoção de PAM e offboarding.
- `docs/pop-02-setup-guardrails-e-rede.md`: Procedimento operacional padrão de Landing Zone, Guardrails e Rede Segura.

## Resultado (Antes vs. Depois)
| Domínio | Antes (Legado) | Depois (Remediado) |
| :--- | :--- | :--- |
| **Acesso à VM** | SSH (22) aberto para `0.0.0.0/0` + IP Público | VM privada + SSH exclusivo via **IAP** (`35.235.240.0/20`) |
| **IAM de Aplicação** | Service Account com `roles/editor` no projeto | `roles/storage.objectViewer` apenas no bucket |
| **Higiene de Identidades** | 3 Service Accounts (1 órfã) | 2 Service Accounts (órfã removida) |
| **FinOps / Storage** | Bucket sem *lifecycle* e sem *labels* | *Lifecycle* 30/90 dias + *labels* de custo |
