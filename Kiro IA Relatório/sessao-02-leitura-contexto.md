# Sessão 02 — Leitura de Contexto do Projeto

**Data:** 2026-12-03  
**Tipo:** Leitura / Contextualização  

---

## Contexto

O usuário pediu que o Kiro lesse os arquivos `CHALLENGE.md` e `README.md` para obter contexto do projeto, sem realizar nenhuma ação sem autorização.

---

## Ações realizadas

1. **Leitura do `CHALLENGE.md`**
   - Objetivo do desafio: subir Moodle com Docker localmente + provisionar infraestrutura AWS com Terraform
   - Entregáveis identificados: Docker local, módulos Terraform, `user_data.sh`, `docs/architecture-design.md`, workflow CI/CD
   - Restrições do AWS Learn Lab: sem IAM roles/usuários, sem Route 53, ACM ou CloudFront
   - Pontuação total: 100 pontos

2. **Leitura do `README.md`**
   - Confirmação da estrutura do repositório
   - O que já vem pronto no template vs. o que precisa ser implementado
   - Pré-requisitos: Docker 24+, Terraform 1.5+, AWS CLI 2.x, Git, Python 3.8+
   - Fluxo de comandos Docker e instruções de health check

---

## Resumo do contexto obtido

| Aspecto | Detalhe |
|---------|---------|
| Projeto | Moodle Docker AWS Challenge (UniFAAT - ADS - DevOps) |
| Stack | Docker + PostgreSQL 15 + Terraform + AWS EC2 + RDS |
| Já pronto | Docker local, health check, 3 workflows CI/CD, documentação |
| A implementar | Módulos Terraform (`networking`, `compute`, `database`), `user_data.sh`, `architecture-design.md`, `terraform-plan.yml` |
| Restrição crítica | AWS Learn Lab: sem IAM, Route 53, ACM, CloudFront |
| Critério eliminatório | `docs/architecture-design.md` obrigatório |

---

## Arquivos afetados

- Nenhum arquivo criado ou modificado nesta sessão (apenas leitura)
