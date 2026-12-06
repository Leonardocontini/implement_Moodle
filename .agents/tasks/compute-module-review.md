# Revisão do módulo compute — Terraform / AWS Academy Learner Lab

## Resumo executivo

O módulo está funcionalmente correto e compatível com as restrições do Learner Lab (sem criação de IAM, usa `LabInstanceProfile`, região `us-east-1`). Há **um problema crítico** (senha fixa do admin do Moodle em texto claro no `user_data.sh`), **dois problemas altos** (escapes `$$` incorretos em variáveis de shell misturadas com variáveis Terraform dentro de heredocs, e comportamento silencioso no login do `.env` gravado sem set +x completo), e **dois problemas médios/baixos** de segurança e resiliência. Os demais itens verificados (espera pelo RDS, security groups, `sensitive = true` nas variáveis do banco) estão implementados corretamente.

---

## 1. CRÍTICO — Senha fixa do admin do Moodle em texto claro

### Evidência

`user_data.sh`, linhas 97–99 (dentro do heredoc que gera `/opt/moodle/aws/.env`):

```bash
MOODLE_USERNAME=admin
MOODLE_PASSWORD=Admin1234!
MOODLE_SITE_NAME=Moodle Challenge
```

As credenciais `admin` / `Admin1234!` estão hardcoded diretamente no script. O `.env` resultante fica gravado em disco na EC2 (`/opt/moodle/aws/.env`), e qualquer pessoa com acesso à instância (ou ao repositório Git) vê a senha.

### Correção pontual

Adicionar duas variáveis ao módulo compute:

**`variables.tf`** — acrescentar:
```hcl
variable "moodle_admin_user" {
  type        = string
  default     = "admin"
  description = "Usuário administrador do Moodle."
}

variable "moodle_admin_password" {
  type        = string
  sensitive   = true
  description = "Senha do administrador do Moodle. Nunca deve aparecer em logs ou no repositório."
}

variable "moodle_site_name" {
  type        = string
  default     = "Moodle Challenge"
  description = "Nome do site exibido na interface do Moodle."
}
```

**`main.tf`** — adicionar as três variáveis ao `templatefile`:
```hcl
user_data = templatefile("${path.module}/user_data.sh", {
  repo_url            = var.repo_url
  db_host             = var.db_host
  db_port             = tostring(var.db_port)
  db_name             = var.db_name
  db_username         = var.db_username
  db_password         = var.db_password
  moodle_admin_user    = var.moodle_admin_user
  moodle_admin_password = var.moodle_admin_password
  moodle_site_name     = var.moodle_site_name
})
```

**`user_data.sh`** — substituir os valores fixos no heredoc do `.env`:
```bash
MOODLE_USERNAME=${moodle_admin_user}
MOODLE_PASSWORD=${moodle_admin_password}
MOODLE_SITE_NAME=${moodle_site_name}
```

Declarar `moodle_admin_password` também no módulo raiz (`terraform/variables.tf`) com `sensitive = true` e repassar ao módulo `compute` em `terraform/main.tf`.

---

## 2. ALTO — Escapes `$$` incorretos dentro do heredoc `COMPOSE_EOF`

### Evidência

`user_data.sh`, linhas 72–92 (heredoc do `docker-compose.yml`):

```bash
cat > /opt/moodle/aws/docker-compose.yml << 'COMPOSE_EOF'
  environment:
    - MOODLE_DATABASE_HOST=$${MOODLE_DATABASE_HOST}
    - MOODLE_DATABASE_PORT_NUMBER=$${MOODLE_DATABASE_PORT_NUMBER}
    ...
COMPOSE_EOF
```

O heredoc usa aspas simples (`<< 'COMPOSE_EOF'`), o que inibe qualquer expansão de variáveis pelo shell. Nesse caso `$${VAR}` **não é processado pelo Terraform nem pelo shell** — o arquivo `docker-compose.yml` resultante terá literalmente `$${MOODLE_DATABASE_HOST}` em vez de `${MOODLE_DATABASE_HOST}`, o que é inválido como variável de ambiente no Docker Compose.

### Por que `$$` é relevante aqui

O `templatefile` do Terraform processa o arquivo `user_data.sh` **antes** do script rodar na EC2. Para variáveis que devem sobreviver ao processamento do Terraform e ser expandidas pelo shell (ou pelo Docker Compose), usa-se `$${VAR}` → Terraform converte para `${VAR}`. Porém, dentro de um heredoc com aspas simples, o shell **não expande variável nenhuma**, então `$${VAR}` chegaria literalmente ao arquivo de destino como `$${VAR}`.

### Correção pontual

Trocar as aspas simples pelo heredoc sem aspas, e manter `$${VAR}` para que o Terraform produza `${VAR}` no arquivo final:

```bash
cat > /opt/moodle/aws/docker-compose.yml << COMPOSE_EOF
  environment:
    - MOODLE_DATABASE_HOST=$${MOODLE_DATABASE_HOST}
    ...
COMPOSE_EOF
```

Com o heredoc sem aspas, o Terraform converte `$${MOODLE_DATABASE_HOST}` → `${MOODLE_DATABASE_HOST}`, que o Docker Compose interpreta corretamente como referência à variável de ambiente definida no `.env`.

**Atenção:** verificar todas as outras ocorrências de `$${...}` no script e classificar cada uma:
- Variável que deve virar `${VAR}` no arquivo destino → `$${VAR}` em heredoc sem aspas ✓
- Variável de shell local (não vai a arquivo) → `$VAR` ou `${VAR}` normalmente, fora de heredoc ✓

As ocorrências fora de heredocs (linhas de `echo`, `curl`, `bash -c`, `git clone`) estão corretas: `$${COMPOSE_DIR}`, `$${COMPOSE_VERSION}`, `$${REPO_URL}`, `$${DB_HOST}`, `$${DB_PORT}` e `$${MAX_ATTEMPTS}` são todas variáveis locais do script. O Terraform as converte para `${COMPOSE_DIR}` etc., que o bash expande corretamente em tempo de execução.

---

## 3. ALTO — `set +x` ao gravar o `.env` não protege completamente o log

### Evidência

`user_data.sh`, linha 90:

```bash
set +x  # não imprime a senha no log
cat > /opt/moodle/aws/.env << ENV_EOF
...
MOODLE_DATABASE_PASSWORD=$DB_PASS
...
ENV_EOF
set -x
```

O `set +x` antes do `cat` evita que o comando `cat` seja impresso — mas o heredoc inteiro é expandido pelo shell antes de ser passado ao `cat`, portanto `$DB_PASS` **já está em texto claro no conteúdo expandido** quando o shell executa o bloco. O que `set +x` evita é a linha `+ cat > /opt/moodle/aws/.env` aparecer no log — não o conteúdo. Se `set -e` falhar dentro do bloco e o shell fizer trace por outro mecanismo, a senha pode vazar.

A proteção real já está parcialmente feita: `DB_PASS` é atribuída entre `set +x` / `set -x` (linhas 24–27), e o `.env` recebe `chmod 600`. Contudo, a proteção é melhor com `printenv` ou `printf` em vez de expansão inline, especialmente para a senha recém-adicionada do admin do Moodle.

### Correção pontual

Usar `printf` com referências de variável em vez do heredoc expandido para as linhas sensíveis, ou exportar as variáveis e usar `envsubst` a partir de um template com placeholders. Alternativamente, aceitar o nível de risco atual e documentar explicitamente que `set +x` apenas suprime o trace do comando, não o conteúdo.

---

## 4. MÉDIO — Egress irrestrito no `sg_app`

### Evidência

`networking/main.tf`, linhas 90–96:

```hcl
egress {
  description = "Saida irrestrita: EC2 precisa acessar RDS, DockerHub e atualizacoes"
  from_port   = 0
  to_port     = 0
  protocol    = "-1"
  cidr_blocks = ["0.0.0.0/0"]
}
```

Permite todo protocolo e toda porta de saída da EC2. Para um ambiente de laboratório com pull de imagens Docker e clonagem de repositório, essa regra é pragmaticamente necessária e amplamente utilizada. Contudo, ela viola o princípio do menor privilégio formalmente: a EC2 não precisa, por exemplo, de saída SMTP (25) ou de acessar qualquer endereço em qualquer porta.

### Avaliação

No contexto do Learner Lab, restringir o egress dificultaria o `dnf install`, o `git clone`, o `curl` para o Docker Compose e o pull das imagens. **A regra atual é aceitável para laboratório**, mas deve ser documentada como desvio consciente, não como boa prática para produção.

### Correção pontual (opcional, mas recomendada para documentação)

Adicionar um comentário explícito no recurso:

```hcl
# DESVIO CONSCIENTE: egress irrestrito é necessário para dnf, git clone,
# Docker Hub e atualizações. Em produção, restringir às portas 443 (HTTPS),
# 80 (HTTP), 5432 (PostgreSQL) e ao CIDR da VPC.
```

---

## 5. BAIXO — `instance_type` fixo em `terraform/main.tf` ignora a variável do módulo

### Evidência

`terraform/main.tf`, linha 44:

```hcl
instance_type = "t3.micro"
```

O módulo compute declara `var.instance_type` com `default = "t3.micro"`, e o módulo raiz também declara `var.instance_type` em `terraform/variables.tf`. Porém, ao chamar o módulo compute, o valor é fixado como literal `"t3.micro"` em vez de usar `var.instance_type`. Isso faz com que a variável do módulo raiz seja declarada mas nunca repassada ao módulo, tornando-a inoperante.

### Correção pontual

Em `terraform/main.tf`, trocar:
```hcl
instance_type = "t3.micro"
```
por:
```hcl
instance_type = var.instance_type
```

---

## Itens verificados e conformes

| Item | Status |
|------|--------|
| Sem criação de `aws_iam_role` ou `aws_iam_instance_profile` | ✅ Correto — `iam_instance_profile = "LabInstanceProfile"` hardcoded |
| Região `us-east-1` | ✅ Default em `terraform/variables.tf` |
| `db_username` e `db_password` com `sensitive = true` | ✅ Em `variables.tf` do módulo e do módulo raiz |
| Espera pelo RDS antes de subir o Moodle | ✅ Loop TCP na porta 5432 (linhas 118–130), 40 tentativas × 15 s = 10 min máx |
| SSH restrito (não `0.0.0.0/0`) com validação | ✅ Validation block em `terraform/variables.tf` |
| RDS em subnet privada, porta 5432 apenas do `sg-app` | ✅ `sg_db` usa `security_groups`, não CIDR |
| `root_block_device` criptografado | ✅ `encrypted = true` |
| `.env` com `chmod 600` | ✅ Linha 101 do `user_data.sh` |
| `user_data_replace_on_change = true` | ✅ Força recriação quando o script muda |

---

## Resumo de prioridades

| # | Prioridade | Problema | Arquivo(s) |
|---|-----------|----------|-----------|
| 1 | 🔴 CRÍTICO | Senha `Admin1234!` do admin do Moodle hardcoded | `user_data.sh:97-99`, `main.tf`, `variables.tf` |
| 2 | 🟠 ALTO | Heredoc com aspas simples torna `$${VAR}` literal no `docker-compose.yml` | `user_data.sh:67` |
| 3 | 🟠 ALTO | `set +x` não impede expansão da senha em heredoc | `user_data.sh:90-100` |
| 4 | 🟡 MÉDIO | Egress irrestrito no `sg_app` (desvio do menor privilégio) | `networking/main.tf:90-96` |
| 5 | 🔵 BAIXO | `instance_type` fixo no módulo raiz ignora `var.instance_type` | `terraform/main.tf:44` |
