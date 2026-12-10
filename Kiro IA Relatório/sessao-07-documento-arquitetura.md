# Sessão 07 — Geração do Documento de Arquitetura

**Data:** 2026-12-04  
**Tipo:** Implementação — Documentação Obrigatória  

---

## Contexto

O usuário solicitou o preenchimento do Entregável 3 da prova: geração do arquivo `docs/architecture-design.md` a partir do template `docs/architecture-design-template.md`, sem fugir do design já implementado no Terraform.

Este é um entregável **eliminatório** — sua ausência zera toda a nota da parte prática da prova.

---

## Ações realizadas

1. **Leitura do template** `docs/architecture-design-template.md` para identificar todas as seções obrigatórias.
2. **Leitura dos módulos Terraform implementados** para garantir que o documento reflete exatamente o que foi codificado:
   - `terraform/modules/networking/main.tf`
   - `terraform/modules/compute/main.tf`
   - `terraform/modules/database/main.tf`
3. **Geração do `docs/architecture-design.md`** com todas as seções preenchidas.

---

## Seções geradas

| Seção | Conteúdo |
|-------|---------|
| Visão Geral | Descrição da solução: VPC, EC2 t3.micro, RDS PostgreSQL 15, Docker, user_data.sh, restrições do Learn Lab |
| Diagrama de Arquitetura | Diagrama ASCII mostrando VPC `10.0.0.0/16`, subnets públicas/privadas, IGW, EC2, RDS, sg-app, sg-db e fluxo de acesso |
| Decisões de Design | Tabela com justificativas para cada escolha: instância, AMI, topologia, IAM, porta HTTP, estado local |
| Componentes | Descrição detalhada de cada recurso: VPC, 4 subnets, IGW, route table, sg-app, sg-db, EC2, RDS |
| Segurança | Isolamento de rede, menor privilégio nos SGs, credenciais sensíveis, LabInstanceProfile, criptografia EBS |
| Escalabilidade | Limitações do Lab e caminhos de evolução para produção (ALB, Auto Scaling, Multi-AZ, HTTPS, Secrets Manager) |
| Custo Estimado | EC2 ~$8,47 + RDS ~$25,92 + EBS ~$1,60 + transferência ~$0,90 = **~$36,89/mês** |

---

## Arquivos afetados

- `docs/architecture-design.md` — criado
