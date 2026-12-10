# Tasks — Módulo Compute

Lista de tarefas de implementação do módulo `compute` e das correções aplicadas durante o desenvolvimento.

---

## Implementação inicial

- [x] Criar `terraform/modules/compute/variables.tf` com todas as variáveis necessárias (`project_name`, `subnet_id`, `sg_app_id`, `key_name`, `instance_type`, `repo_url`, `db_host`, `db_port`, `db_name`, `db_username`, `db_password`)
- [x] Declarar `db_username` e `db_password` com `sensitive = true`
- [x] Criar `terraform/modules/compute/main.tf` com `data "aws_ami"` para Amazon Linux 2023
- [x] Criar `aws_instance` com `iam_instance_profile = "LabInstanceProfile"` (sem `aws_iam_role`)
- [x] Configurar `root_block_device` com 20 GB gp3 e `encrypted = true`
- [x] Injetar `user_data` via `templatefile()` com as variáveis do RDS
- [x] Adicionar `user_data_replace_on_change = true`
- [x] Criar `terraform/modules/compute/outputs.tf` com `public_ip`, `public_dns` e `instance_id`

---

## Script `user_data.sh`

- [x] Adicionar `#!/bin/bash` e `set -euxo pipefail`
- [x] Redirecionar saída para `/var/log/user-data.log` com `exec > >(tee ...)`
- [x] Criar swap de 2 GB com `dd`, `mkswap`, `swapon` e entrada no `/etc/fstab`
- [x] Instalar Docker via `dnf install -y docker` e habilitar com `systemctl enable --now docker`
- [x] Adicionar `ec2-user` ao grupo `docker`
- [x] Instalar Docker Compose v2 como plugin em `/usr/local/lib/docker/cli-plugins/`
- [x] Clonar o repositório do fork em `/opt/moodle`
- [x] Gerar `/opt/moodle/aws/docker-compose.yml` com apenas o serviço Moodle (porta `80:80`)
- [x] Gerar `/opt/moodle/aws/.env` com as credenciais do RDS e aplicar `chmod 600`
- [x] Implementar loop de espera do RDS (40 tentativas × 15 s via `/dev/tcp`)
- [x] Executar `docker compose up -d` em `/opt/moodle/aws/`

---

## Correções de bugs aplicadas

- [x] **Bug 1.1 — senha hardcoded:** remover valores literais `Admin1234!` e `admin` do script; passar como variáveis do `templatefile` com `sensitive = true`
- [x] **Bug 1.2 — heredoc com aspas simples:** remover aspas do delimitador `COMPOSE_EOF` para permitir interpolação correta das variáveis Docker Compose
- [x] **Bug 1.3 — proteção insuficiente de senha no log:** usar `set +x` antes da atribuição de `$DB_PASS` e antes da escrita do `.env`
- [x] **Bug 1.4 — egress sem documentação:** adicionar comentário no `sg-app` explicando o desvio consciente do menor privilégio
- [x] **Bug 1.5 — `instance_type` literal:** corrigir `main.tf` raiz para passar `instance_type = var.instance_type` em vez do literal `"t3.micro"`

---

## Validação

- [x] `terraform validate` retorna `Success! The configuration is valid.`
- [x] `terraform plan` executa sem erros com `terraform.tfvars` preenchido
- [ ] `terraform apply` — executar com credenciais válidas do Learner Lab
- [ ] Verificar log de boot: `ssh ec2-user@<IP> sudo tail -f /var/log/user-data.log`
- [ ] Confirmar Moodle acessível em `http://<DNS_PÚBLICO>`
- [ ] Executar `./scripts/health-check.sh http://<DNS_PÚBLICO>` com exit 0
