# Requirements — Módulo Compute

## O que o módulo precisa fazer

O módulo `compute` provisiona a instância EC2 que executa o Moodle em contêiner Docker na AWS Academy Learner Lab. Ele é o módulo mais complexo do projeto por combinar infraestrutura de nuvem, automação de boot e integração com o banco RDS.

---

## Recursos a criar

1. **`data "aws_ami"`** — buscar a AMI mais recente do Amazon Linux 2023 (x86_64) via data source, sem fixar um ID estático que pode expirar.
2. **`aws_instance`** — instância EC2 `t3.micro` na subnet pública com:
   - Security Group `sg-app` (HTTP 80 público, SSH 22 restrito)
   - `iam_instance_profile = "LabInstanceProfile"` (pré-existente no Lab — sem criar `aws_iam_role`)
   - Key pair `vockey` (pré-existente no Lab)
   - Disco raiz 20 GB gp3 criptografado
   - `user_data` injetado via `templatefile()` com as variáveis do RDS

---

## Restrições do Learner Lab

- **Proibido** declarar `aws_iam_role`, `aws_iam_instance_profile` ou qualquer recurso `aws_iam_*`.
- Usar `iam_instance_profile = "LabInstanceProfile"` diretamente na EC2.
- Região fixa: `us-east-1`.
- Sem HTTPS: acesso via DNS público da EC2 na porta 80.
- Credenciais temporárias com `aws_session_token` obrigatório.

---

## Script `user_data.sh` — requisitos funcionais

O script é executado automaticamente no boot da EC2 e deve:

1. Redirecionar toda saída para `/var/log/user-data.log` para facilitar depuração.
2. Criar swap de 2 GB — a `t3.micro` tem apenas 1 GB de RAM; sem swap o Moodle é morto pelo OOM killer.
3. Instalar Docker Engine via `dnf` e habilitar o serviço com `systemctl`.
4. Instalar Docker Compose v2 como plugin em `/usr/local/lib/docker/cli-plugins/`.
5. Clonar o repositório do fork em `/opt/moodle`.
6. Gerar `/opt/moodle/aws/docker-compose.yml` com apenas o serviço Moodle (sem container de banco — o banco é o RDS).
7. Gerar `/opt/moodle/aws/.env` com as credenciais do RDS, com `chmod 600`.
8. **Nunca imprimir a senha do banco no log** — desativar `set -x` em volta das linhas que a escrevem.
9. Aguardar o RDS aceitar conexões na porta 5432 antes de subir o Moodle (loop com timeout de 40 tentativas × 15 s).
10. Executar `docker compose up -d` em `/opt/moodle/aws/`.

---

## Outputs esperados

| Output | Descrição |
|--------|-----------|
| `public_ip` | IP público da EC2 |
| `public_dns` | DNS público da EC2 (usado na URL do Moodle) |
| `instance_id` | ID da instância (diagnóstico no console AWS) |

---

## Problemas identificados durante a implementação

Durante o desenvolvimento, cinco defeitos foram encontrados e corrigidos:

| # | Defeito | Severidade |
|---|---------|------------|
| 1.1 | `MOODLE_PASSWORD=Admin1234!` em texto claro no repositório | Crítico |
| 1.2 | Heredoc com aspas simples (`<< 'COMPOSE_EOF'`) impedia interpolação de variáveis no Docker Compose | Alto |
| 1.3 | `set +x` protegia apenas o trace, mas o shell já expandia `$DB_PASS` antes da execução | Médio |
| 1.4 | Egress irrestrito no `sg-app` sem comentário documentando o desvio consciente | Baixo |
| 1.5 | `instance_type` passado como literal `"t3.micro"` em vez de `var.instance_type`, tornando a variável inoperante | Baixo |
