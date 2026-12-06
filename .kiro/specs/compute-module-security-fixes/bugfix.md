# Bugfix Requirements Document

## Introduction

Investigação do módulo Terraform `compute` identificou cinco defeitos nos arquivos `terraform/modules/compute/user_data.sh`, `terraform/modules/compute/variables.tf`, `terraform/modules/compute/main.tf`, `terraform/main.tf` e `terraform/modules/networking/main.tf`. Os problemas vão de senha de administrador do Moodle em texto claro no repositório Git (crítico) a um heredoc com aspas simples que impede a interpolação de variáveis no Docker Compose (alto), passando por proteção incompleta de senha em log, egress irrestrito no security group da EC2 e uma variável de tipo de instância declarada mas nunca repassada ao módulo. Todos os defeitos afetam o ambiente AWS Academy Learner Lab (Amazon Linux 2023, RDS PostgreSQL, Terraform + Docker + Moodle Bitnami).

## Bug Analysis

### Current Behavior (Defect)

1.1 WHEN `user_data.sh` é processado pelo `templatefile` do Terraform THEN o sistema grava `MOODLE_PASSWORD=Admin1234!` e `MOODLE_USERNAME=admin` em texto claro no arquivo `/opt/moodle/aws/.env` da EC2 e os valores ficam visíveis no repositório Git

1.2 WHEN o heredoc `COMPOSE_EOF` é delimitado com aspas simples (`<< 'COMPOSE_EOF'`) THEN o sistema grava `$${MOODLE_DATABASE_HOST}` literalmente no `docker-compose.yml` em vez de `${MOODLE_DATABASE_HOST}`, fazendo com que o Docker Compose não expanda as variáveis de ambiente

1.3 WHEN `set +x` é ativado antes do heredoc do `.env` THEN o sistema suprime apenas o trace do comando `cat`, mas o shell já expandiu `$DB_PASS` no conteúdo do heredoc antes da execução, deixando a senha acessível ao mecanismo de trace se outro processo capturar o estado do shell

1.4 WHEN o bloco `egress` do `aws_security_group.sg_app` é criado com `protocol = "-1"` e `cidr_blocks = ["0.0.0.0/0"]` THEN o sistema permite saída de qualquer protocolo e qualquer porta a partir da EC2, violando o princípio do menor privilégio sem documentação explícita do desvio

1.5 WHEN o módulo raiz chama `module "compute"` com `instance_type = "t3.micro"` como literal THEN o sistema ignora `var.instance_type` declarada em `terraform/variables.tf`, tornando a variável inoperante e impedindo que o tipo de instância seja controlado externamente

### Expected Behavior (Correct)

2.1 WHEN `user_data.sh` é processado pelo `templatefile` do Terraform THEN o sistema SHALL injetar `moodle_admin_user`, `moodle_admin_password` e `moodle_site_name` como variáveis Terraform (com `sensitive = true` para a senha), gravando apenas referências de variável no `.env` sem nenhum valor fixo no código-fonte

2.2 WHEN o heredoc `COMPOSE_EOF` é delimitado sem aspas (`<< COMPOSE_EOF`) THEN o sistema SHALL gravar `${MOODLE_DATABASE_HOST}` (e demais variáveis) corretamente no `docker-compose.yml`, permitindo que o Docker Compose expanda as variáveis de ambiente a partir do `.env`

2.3 WHEN linhas sensíveis são escritas no `.env` THEN o sistema SHALL usar `printf` ou equivalente para as linhas que contêm `DB_PASS` e `moodle_admin_password`, ou SHALL documentar explicitamente que `set +x` protege apenas o trace do comando e não o conteúdo expandido

2.4 WHEN o bloco `egress` do `aws_security_group.sg_app` permite saída irrestrita por necessidade do laboratório THEN o sistema SHALL conter um comentário no código Terraform declarando o desvio consciente e as portas que seriam restritas em produção (443, 80, 5432, CIDR da VPC)

2.5 WHEN o módulo raiz chama `module "compute"` THEN o sistema SHALL passar `instance_type = var.instance_type` em vez do literal `"t3.micro"`, tornando a variável declarada operacional

### Unchanged Behavior (Regression Prevention)

3.1 WHEN `user_data.sh` é executado no boot da EC2 THEN o sistema SHALL CONTINUE TO instalar Docker, clonar o repositório, criar `/opt/moodle/aws/docker-compose.yml` e `/opt/moodle/aws/.env`, aguardar o RDS na porta 5432 e subir o Moodle com `docker compose up -d`

3.2 WHEN o RDS ainda não está disponível ao iniciar a EC2 THEN o sistema SHALL CONTINUE TO tentar conexão TCP na porta 5432 até 40 vezes com intervalo de 15 segundos antes de abortar

3.3 WHEN o módulo `compute` é provisionado THEN o sistema SHALL CONTINUE TO usar `LabInstanceProfile` como `iam_instance_profile` sem criar `aws_iam_role` ou `aws_iam_instance_profile` (restrição do AWS Academy Learner Lab)

3.4 WHEN a EC2 é criada THEN o sistema SHALL CONTINUE TO ter `encrypted = true` no `root_block_device`, `associate_public_ip_address = true`, e `user_data_replace_on_change = true`

3.5 WHEN o `sg_db` é avaliado THEN o sistema SHALL CONTINUE TO aceitar conexões na porta 5432 somente a partir do `sg_app` por referência de security group, sem expor o banco a CIDRs externos

3.6 WHEN `db_username` e `db_password` são declarados THEN o sistema SHALL CONTINUE TO ter `sensitive = true` em ambas as variáveis no módulo compute e no módulo raiz

3.7 WHEN a AMI da EC2 é resolvida THEN o sistema SHALL CONTINUE TO usar o data source `aws_ami` para buscar a Amazon Linux 2023 mais recente, sem fixar um AMI ID estático

---

## Bug Condition Derivation

### C(X) — Condição que ativa cada defeito

```pascal
FUNCTION isBugCondition_1_1(X)
  INPUT: X de tipo UserDataScript
  OUTPUT: boolean
  // Defeito 1.1 — senha hardcoded
  RETURN X contém literal "MOODLE_PASSWORD=Admin1234!" OR X contém literal "MOODLE_USERNAME=admin"
END FUNCTION

FUNCTION isBugCondition_1_2(X)
  INPUT: X de tipo HeredocDelimiter
  OUTPUT: boolean
  // Defeito 1.2 — heredoc com aspas simples
  RETURN X.delimiter = "'COMPOSE_EOF'"  // aspas simples presentes
END FUNCTION

FUNCTION isBugCondition_1_3(X)
  INPUT: X de tipo ShellExecution
  OUTPUT: boolean
  // Defeito 1.3 — set +x insuficiente
  RETURN X.uses_heredoc_with_sensitive_var = true AND X.protection = "set+x only"
END FUNCTION

FUNCTION isBugCondition_1_4(X)
  INPUT: X de tipo SecurityGroupEgress
  OUTPUT: boolean
  // Defeito 1.4 — egress irrestrito sem documentação
  RETURN X.protocol = "-1" AND X.cidr = "0.0.0.0/0" AND X.documented_deviation = false
END FUNCTION

FUNCTION isBugCondition_1_5(X)
  INPUT: X de tipo TerraformModuleCall
  OUTPUT: boolean
  // Defeito 1.5 — instance_type literal
  RETURN X.instance_type = literal("t3.micro") AND NOT X.instance_type = var_ref("instance_type")
END FUNCTION
```

### Propriedade Fix Checking

```pascal
// Property: Fix Checking — para cada defeito
FOR ALL X WHERE isBugCondition_1_1(X) DO
  result ← applyFix(X)
  ASSERT result NÃO contém literal "Admin1234!" AND result NÃO contém literal "MOODLE_PASSWORD=admin"
  ASSERT result contém apenas referências de variável templatefile para moodle_admin_password
END FOR

FOR ALL X WHERE isBugCondition_1_2(X) DO
  result ← applyFix(X)
  ASSERT result.docker_compose_yml contém "${MOODLE_DATABASE_HOST}" (sem duplo $)
END FOR

FOR ALL X WHERE isBugCondition_1_5(X) DO
  result ← applyFix(X)
  ASSERT result.instance_type = var.instance_type (referência, não literal)
END FOR
```

### Propriedade Preservation Checking

```pascal
// Property: Preservation Checking
FOR ALL X WHERE NOT isBugCondition(X) DO
  ASSERT F(X) = F'(X)
  // O comportamento funcional do boot (Docker, RDS wait, Moodle up) não muda
END FOR
```
