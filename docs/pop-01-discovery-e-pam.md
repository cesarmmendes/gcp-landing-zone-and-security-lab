# POP 01: Discovery, Governança IAM e Baseline Automatizado

**Fase:** Discovery & Baseline  
**Pilares:** Segurança, Privacidade e Compliance / Excelência Operacional  
**Objetivo:** Estabelecer acesso seguro **Just-in-Time (PAM)**, validar identidade e maturidade de IaC e extrair o inventário completo de ativos via `gcloud` CLI.

## 1. Modelo de Governança IAM (2 Perfis via PAM)
| Perfil (*Entitlement*) | Escopo | Tempo Máx. | Aprovação |
| :--- | :--- | :--- | :--- |
| **Operação e Rotina** | Diagnóstico, logs, troubleshooting e ajustes operacionais baseados nos serviços ativos do cliente | 2h a 4h | Automática (com justificativa/ticket) |
| **Crítico / Emergência** | Alterações de IAM, rede/firewall, Org Policies e exclusão de recursos críticos | 30 min a 1h | Coordenador |

> *Nota:* Rotinas automáticas (monitoramento, backups e pipelines) continuam utilizando *Service Accounts* dedicadas.

## 2. Pré-requisitos Operacionais
1. Isolar contas Super Admin em perfil dedicado no navegador (nunca usar aba anônima).
2. Confirmar se o cliente já utiliza IaC (Terraform/Pulumi) para evitar **State Drift** (nunca criar um `tfstate` paralelo para os mesmos recursos).
3. Habilitar `cloudasset.googleapis.com` no projeto ativo do Cloud Shell antes da coleta.

## 3. Pontos de Atenção no Diagnóstico
- **VPC `default`:** Mais de 40 subnets/rotas no resumo de serviços indica que a VPC padrão ainda está ativa.
- **IAM Crítico:** Service Accounts com `roles/editor` ou usuários humanos com `roles/owner` permanente.
- **Org Policies:** Conferir políticas ativas (ex: `uniformBucketLevelAccess`) antes de aplicar automações.

## 4. Offboarding (Encerramento)
1. Cancelar *Grants* ativos e remover os *Entitlements* no PAM.
2. Revogar permissões restantes e *Service Accounts* criadas pela operação.
3. Gerar evidência do *Cloud Asset Inventory* retornando vazio para o domínio gerenciado.
