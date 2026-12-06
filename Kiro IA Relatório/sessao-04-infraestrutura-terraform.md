# Sessão 04 — Implementação da Infraestrutura Terraform

**Data:** 2026-12-03  
**Tipo:** Implementação — Infraestrutura como Código  

---

## Contexto

O usuário forneceu um prompt de engenheiro DevOps completo com todos os requisitos para implementar
a infraestrutura Terraform do desafio do zero. Antes de escrever qualquer código, o Kiro leu os
arquivos de referência obrigatórios do repositório.

---

## Arquivos lidos antes da implementação

| Arquivo | Propósito |
|---------|-----------|
| `docker/docker-compose.yml` | Nomes exatos das variáveis de ambiente do Moodle |
| `docker/.env.example` | Nomes das variáveis: `MOODLE_DATABASE_HOST`, `MOODLE_DATABASE_PORT_NUMBER`, etc. |
| `tests/test_terraform_module_structure.py` | Estrutura de arquivos esperada em `terraform/modules/` |
| `tests/test_todo_comments.py` | Exige `# TODO:` em todo arquivo `.tf`, `.sh`, `.yml` (exceto `versions.tf`) |
| `.gitignore` | Padrões de segurança já cobertos |
| `docs/security-practices.md` | Boas práticas: sensitive, least privilege, LabRole via data source |

---

## Conflitos e observações registrados

1. **`.gitignore` não cobre `.terraform/`** — a pasta gerada pelo `terraform init` não está listada. O aluno deve adicioná-la manualmente (fora do escopo de modificação desta sessão).
2. **`security-practices.md` menciona `ec2_public_key`**, mas o enunciado da prova usa `key_name = "vockey"` (key pair pré-existente). O enunciado teve prioridade — `ec2_public_key` não foi declarado.
3. **Nenhum conflito bloqueante** com os testes.

---

## Arquivos criados

### Raiz `terraform/`

| Arquivo | Conteúdo |
|---------|----------|
| `terraform/versions.tf` | `required_version >= 1.5`, provider `hashicorp/aws ~> 5.0` |
| `terraform/providers.tf` | Provider AWS com `region = var.aws_region` e `default_tags` |
| `terraform/variables.tf` | Variáveis da raiz: `aws_region`, `project_name`, `ssh_allowed_cidr` (com validação), `key_name`, `db_name`, `db_username`, `db_password` (com validação), `repo_url` |
| `terraform/outputs.tf` | `public_ip`, `public_dns`, `moodle_url`, `rds_endpoint` (sem expor senha) |
| `terraform/terraform.tfvars.example` | Valores fictícios com comentários `# TODO:` |

### Módulo `networking`

| Arquivo | Conteúdo |
|---------|----------|
| `modules/networking/variables.tf` | `project_name`, `vpc_cidr`, `public_subnet_cidrs`, `private_subnet_cidrs`, `azs`, `ssh_allowed_cidr` |
| `modules/networking/main.tf` | VPC, 2 subnets públicas, 2 subnets privadas, IGW, route table pública + associations, `sg-app` (HTTP 80 + SSH 22 restrito), `sg-db` (5432 somente de `sg-app`) |
| `modules/networking/outputs.tf` | `vpc_id`, `public_subnet_ids`, `private_subnet_ids`, `sg_app_id`, `sg_db_id` |

### Módulo `database`

| Arquivo | Conteúdo |
|---------|----------|
| `modules/database/variables.tf` | `project_name`, `private_subnet_ids`, `sg_db_id`, `db_name`, `db_username` (sensitive), `db_password` (sensitive) |
| `modules/database/main.tf` | `aws_db_subnet_group` + `aws_db_instance` PostgreSQL 15 `db.t3.micro`, `publicly_accessible = false`, `skip_final_snapshot = true` |
| `modules/database/outputs.tf` | `db_host` (`.address`, sem porta), `db_port`, `db_name`, `db_username` (sensitive), `db_password` (sensitive) |

### Módulo `compute`

| Arquivo | Conteúdo |
|---------|----------|
| `modules/compute/variables.tf` | `project_name`, `subnet_id`, `sg_app_id`, `key_name`, `instance_type`, `repo_url`, `db_host`, `db_port`, `db_name`, `db_username` (sensitive), `db_password` (sensitive) |
| `modules/compute/main.tf` | `data aws_ami` Amazon Linux 2023 + `aws_instance` t3.micro, `iam_instance_profile = "LabInstanceProfile"`, `templatefile` para `user_data.sh`, disco 20 GB gp3 |
| `modules/compute/outputs.tf` | `public_ip`, `public_dns`, `instance_id` |
| `modules/compute/user_data.sh` | Swap 2 GB → Docker → Docker Compose v2 → clone do repo → `.env` + `docker-compose.yml` AWS → aguarda RDS → `docker compose up -d` |

---

## Fluxo de dependências entre módulos

```
networking → database → compute
    │               │
    │               └── db_host, db_port, db_name, db_username, db_password
    │
    └── public_subnet_ids[0] → compute (subnet_id)
    └── sg_app_id             → compute
    └── private_subnet_ids    → database
    └── sg_db_id              → database
```

---

## Decisões de segurança aplicadas

- `ssh_allowed_cidr` tem validação que rejeita `0.0.0.0/0`
- `db_password` tem validação de tamanho mínimo e caracteres proibidos pelo RDS
- `sg-db` usa `security_groups` como origem (nunca CIDR)
- `publicly_accessible = false` no RDS
- `iam_instance_profile = "LabInstanceProfile"` — sem criar recursos IAM
- Senha nunca impressa no log (`set +x` em volta das linhas que a escrevem)
- `.env` gerado com `chmod 600`

---

## Comandos de validação para o aluno executar

```bash
# 1. Dentro de terraform/
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan   # requer terraform.tfvars com valores reais

# 2. Na raiz do repositório
cd tests && pytest -v
```

---

## Arquivos afetados

- `terraform/versions.tf` — criado
- `terraform/providers.tf` — criado
- `terraform/main.tf` — criado
- `terraform/variables.tf` — criado
- `terraform/outputs.tf` — criado
- `terraform/terraform.tfvars.example` — criado
- `terraform/modules/networking/main.tf` — criado
- `terraform/modules/networking/variables.tf` — criado
- `terraform/modules/networking/outputs.tf` — criado
- `terraform/modules/database/main.tf` — criado
- `terraform/modules/database/variables.tf` — criado
- `terraform/modules/database/outputs.tf` — criado
- `terraform/modules/compute/main.tf` — criado
- `terraform/modules/compute/variables.tf` — criado
- `terraform/modules/compute/outputs.tf` — criado
- `terraform/modules/compute/user_data.sh` — criado
