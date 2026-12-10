# Design — Módulo Compute

## Decisões de arquitetura

### AMI via data source

Usar `data "aws_ami"` com `most_recent = true` e filtro `al2023-ami-2023*-x86_64` garante que o Terraform sempre resolve a AMI mais recente disponível na conta. Fixar um AMI ID estático causaria falha assim que a AWS desativasse aquela AMI — o que acontece periodicamente.

### Tipo de instância: `t3.micro`

Escolhida por ser a menor instância com suporte a burstable CPU e rede moderada, compatível com o ambiente de laboratório. O Moodle requer ao menos 512 MB de RAM; a `t3.micro` tem 1 GB. Para compensar a memória limitada, o `user_data.sh` cria um **swap de 2 GB** no boot, evitando que o processo do Moodle seja morto pelo OOM killer.

### `LabInstanceProfile` sem criar recursos IAM

O AWS Academy Learner Lab bloqueia `aws_iam_role` e `aws_iam_instance_profile` com `AccessDenied`. O instance profile `LabInstanceProfile` é pré-existente no ambiente do Lab e atribuído diretamente via `iam_instance_profile = "LabInstanceProfile"` na `aws_instance`. Nenhum bloco `resource "aws_iam_*"` é declarado.

### Credenciais via `templatefile()`

As variáveis sensíveis do RDS (`db_host`, `db_port`, `db_name`, `db_username`, `db_password`) são injetadas no `user_data.sh` pelo Terraform via `templatefile("${path.module}/user_data.sh", { ... })`. Isso mantém os valores fora do repositório — eles vêm de `terraform.tfvars` (coberto pelo `.gitignore`) ou de variáveis de ambiente `TF_VAR_*`.

### Proteção da senha no log de boot

O script usa `set -euxo pipefail` para facilitar depuração, mas desativa `set -x` temporariamente em volta das linhas que escrevem `$DB_PASS` no `.env`:

```bash
set +x
DB_PASS="${db_password}"
set -x
```

Isso impede que a senha apareça no `/var/log/user-data.log`, que é legível por qualquer usuário com acesso à instância.

### Heredoc sem aspas simples no delimitador

O `docker-compose.yml` gerado na EC2 precisa conter referências como `${MOODLE_DATABASE_HOST}` para que o Docker Compose expanda as variáveis do `.env` em tempo de execução. Um heredoc com delimitador entre aspas simples (`<< 'COMPOSE_EOF'`) suprime toda interpolação do shell — o Terraform substituiria as variáveis corretamente, mas o shell gravaria `$${MOODLE_DATABASE_HOST}` literalmente. O delimitador é usado **sem aspas** (`<< COMPOSE_EOF`), e as variáveis do shell que não vêm do Terraform são escapadas com `$${VAR}`.

### `user_data_replace_on_change = true`

Garante que qualquer mudança nas variáveis do banco (host, senha, etc.) força a recriação da EC2 no próximo `terraform apply`, evitando que a instância fique com configuração desatualizada.

### Porta 80 em vez de 8080

O ambiente Docker local usa `8080:80` por conveniência. Na AWS, o `sg-app` libera apenas a porta 80. O `docker-compose.yml` gerado na EC2 usa `80:80`. Isso mantém a URL do Moodle sem número de porta: `http://<DNS_PÚBLICO>`.

### Disco: 20 GB gp3 criptografado

20 GB é suficiente para o SO (Amazon Linux 2023), o Docker, as imagens do Moodle e os dados iniciais. `gp3` tem melhor custo-desempenho que `gp2`. `encrypted = true` ativa criptografia em repouso sem custo adicional.
