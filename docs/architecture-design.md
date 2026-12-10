# Design de Arquitetura

## Visão Geral

Esta solução provisiona a infraestrutura necessária para executar o Moodle 4.x na AWS usando Terraform como ferramenta de Infrastructure as Code. O ambiente é composto por uma VPC dedicada (`10.0.0.0/16`) na região `us-east-1`, com subnets públicas para a camada de aplicação e subnets privadas para o banco de dados.

O Moodle roda em um contêiner Docker sobre uma instância EC2 `t3.micro` com Amazon Linux 2023. O banco de dados é uma instância RDS PostgreSQL 15 (`db.t3.micro`) posicionada em subnets privadas, sem acesso público, acessível apenas pela EC2 via Security Group. A inicialização da aplicação é totalmente automatizada pelo script `user_data.sh`, que instala o Docker, clona o repositório e sobe o Moodle com `docker compose up -d` no boot da instância.

As decisões de design foram guiadas pelas restrições do AWS Academy Learner Lab: sem criação de recursos IAM, sem Route 53, ACM ou CloudFront, e uso do instance profile `LabInstanceProfile` pré-existente. O acesso ao Moodle é feito via DNS público da EC2 na porta 80 (HTTP). Toda a infraestrutura é destruível e recriável com `terraform destroy` e `terraform apply`, sem dependências manuais no console AWS.

---

## Diagrama de Arquitetura

```
                        INTERNET
                            │
                            ▼
                   ┌─────────────────┐
                   │  Internet       │
                   │  Gateway (IGW)  │
                   └────────┬────────┘
                            │
              ┌─────────────────────────────────────────────────┐
              │  VPC: 10.0.0.0/16  (us-east-1)                  │
              │                                                  │
              │  ┌──────────────────────────────────────────┐   │
              │  │  Route Table Pública: 0.0.0.0/0 → IGW    │   │
              │  └──────────────────────────────────────────┘   │
              │                                                  │
              │  ┌───────────────────┐  ┌───────────────────┐   │
              │  │ Subnet Pública 1  │  │ Subnet Pública 2  │   │
              │  │ 10.0.1.0/24      │  │ 10.0.4.0/24       │   │
              │  │ us-east-1a       │  │ us-east-1b        │   │
              │  │                  │  │                   │   │
              │  │  ┌────────────┐  │  │                   │   │
              │  │  │  EC2       │  │  │                   │   │
              │  │  │ t3.micro   │  │  │                   │   │
              │  │  │ [sg-app]   │  │  │                   │   │
              │  │  │  :80 :22   │  │  │                   │   │
              │  │  └─────┬──────┘  │  │                   │   │
              │  └────────┼─────────┘  └───────────────────┘   │
              │           │                                      │
              │           │ porta 5432 (sg-db ← sg-app)         │
              │           ▼                                      │
              │  ┌───────────────────┐  ┌───────────────────┐   │
              │  │ Subnet Privada 1  │  │ Subnet Privada 2  │   │
              │  │ 10.0.2.0/24      │  │ 10.0.3.0/24       │   │
              │  │ us-east-1a       │  │ us-east-1b        │   │
              │  │                  │  │                   │   │
              │  │  ┌────────────┐  │  │                   │   │
              │  │  │  RDS       │  │  │                   │   │
              │  │  │ PostgreSQL │  │  │                   │   │
              │  │  │    15      │  │  │                   │   │
              │  │  │ [sg-db]    │  │  │                   │   │
              │  │  │ db.t3.micro│  │  │                   │   │
              │  │  └────────────┘  │  │                   │   │
              │  └───────────────────┘  └───────────────────┘   │
              └─────────────────────────────────────────────────┘

Fluxo de acesso:
  Usuário → Internet → IGW → EC2 (sg-app: :80) → RDS (sg-db: :5432)
  Admin   → Internet → IGW → EC2 (sg-app: :22, CIDR restrito)
```

---

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.micro` | Menor instância com suporte a 1 GB de RAM e rede moderada. Suficiente para o ambiente de laboratório com swap de 2 GB configurado pelo `user_data.sh` para evitar OOM killer. |
| Engine do banco de dados | RDS PostgreSQL 15 | Mesma versão usada no ambiente Docker local (`postgres:15`), garantindo paridade entre o ambiente local e a nuvem. Totalmente compatível com o Moodle 4.x. |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível no Learn Lab. Custo mínimo para ambiente educacional; sem requisitos de performance de produção. |
| AMI da EC2 | Amazon Linux 2023 | AMI oficial da AWS com suporte nativo ao `dnf` para instalação do Docker. `most_recent = true` via data source garante sempre a versão mais recente sem fixar um ID que pode expirar. |
| Topologia de rede | 1 VPC + 2 subnets públicas + 2 subnets privadas | EC2 em subnet pública para receber DNS e IP públicos. RDS em subnets privadas para isolamento. Duas AZs diferentes nas subnets privadas são exigidas pelo `aws_db_subnet_group`. |
| Acesso IAM na EC2 | `LabInstanceProfile` via atribuição direta | O Learn Lab bloqueia a criação de `aws_iam_role` e `aws_iam_instance_profile`. O instance profile `LabInstanceProfile` é pré-existente no ambiente e atribuído diretamente na EC2. |
| Inicialização da aplicação | `user_data.sh` via `templatefile()` | Automatiza toda a instalação: swap, Docker, Docker Compose v2, clone do repositório e `docker compose up -d`. Elimina a necessidade de acesso manual SSH após o deploy. |
| Porta de acesso HTTP | 80 | O Learn Lab não permite ACM nem CloudFront, impossibilitando HTTPS. O sg-app libera a porta 80 publicamente. O `docker-compose.yml` AWS mapeia `80:80`. |
| Estado do Terraform | Backend local | Backend S3 não é necessário para ambiente de laboratório individual. O `terraform.tfstate` está coberto pelo `.gitignore`. |

---

## Componentes

### VPC

- **Nome:** `moodle-vpc`
- **CIDR:** `10.0.0.0/16`
- **Região:** `us-east-1`
- **DNS:** `enable_dns_support = true` e `enable_dns_hostnames = true`

A VPC isola toda a infraestrutura do Moodle em uma rede privada dedicada. `enable_dns_hostnames = true` é obrigatório para que a EC2 receba um DNS público no formato `ec2-X-X-X-X.compute-1.amazonaws.com`, usado para acessar o Moodle no navegador.

### Subnets

| Nome | Tipo | CIDR | AZ | Recurso hospedado |
|---|---|---|---|---|
| `moodle-public-subnet-1` | Pública | `10.0.1.0/24` | `us-east-1a` | EC2 (Moodle) |
| `moodle-public-subnet-2` | Pública | `10.0.4.0/24` | `us-east-1b` | Reserva / disponibilidade |
| `moodle-private-subnet-1` | Privada | `10.0.2.0/24` | `us-east-1a` | RDS PostgreSQL |
| `moodle-private-subnet-2` | Privada | `10.0.3.0/24` | `us-east-1b` | RDS (AZ secundária exigida pelo subnet group) |

As subnets públicas têm `map_public_ip_on_launch = true`, garantindo IP público automático para a EC2. As subnets privadas não têm rota para o Internet Gateway, impedindo acesso externo direto ao banco.

### Internet Gateway e Route Table

- **Internet Gateway:** `moodle-igw` — conecta a VPC à internet pública. Sem ele, nenhum recurso seria acessível externamente.
- **Route Table pública:** `moodle-public-rt` — contém a rota `0.0.0.0/0 → moodle-igw`, associada às duas subnets públicas via `aws_route_table_association`.
- **Subnets privadas:** usam a route table principal da VPC (sem rota para o IGW). Não há NAT Gateway — o RDS não precisa de acesso à internet.

### Security Group — EC2 (`sg-app`)

- **Nome:** `moodle-app-sg`
- **Associado a:** instância EC2

| Direção | Protocolo | Porta | Origem | Motivo |
|---|---|---|---|---|
| Ingress | TCP | 80 | `0.0.0.0/0` | HTTP público — Moodle precisa ser acessível por qualquer navegador |
| Ingress | TCP | 22 | `var.ssh_allowed_cidr` (IP do aluno `/32`) | SSH restrito — acesso administrativo com menor privilégio |
| Egress | Todos | Todos | `0.0.0.0/0` | EC2 precisa acessar o RDS (porta 5432), DockerHub e atualizações do sistema |

### Security Group — RDS (`sg-db`)

- **Nome:** `moodle-db-sg`
- **Associado a:** instância RDS

| Direção | Protocolo | Porta | Origem | Motivo |
|---|---|---|---|---|
| Ingress | TCP | 5432 | `sg-app` (ID do Security Group da EC2) | PostgreSQL acessível apenas pela EC2 — nunca por CIDR externo |

Nenhuma regra de egress foi declarada (default: bloqueado). O banco não inicia conexões — apenas responde às da EC2.

### Instância EC2

- **Nome:** `moodle-ec2`
- **AMI:** Amazon Linux 2023 x86_64 (mais recente, via `data "aws_ami"`)
- **Tipo:** `t3.micro`
- **Subnet:** `moodle-public-subnet-1` (`us-east-1a`)
- **Security Group:** `sg-app`
- **Key pair:** `vockey` (pré-existente no Learn Lab)
- **Instance profile:** `LabInstanceProfile` (pré-existente no Learn Lab)
- **Disco:** 20 GB gp3, criptografado
- **user_data.sh:** executado no boot — cria swap de 2 GB, instala Docker e Docker Compose v2, clona o repositório, gera `/opt/moodle/aws/.env` com as credenciais do RDS, aguarda o RDS aceitar conexões e executa `docker compose up -d`

### RDS PostgreSQL

- **Identificador:** `moodle-rds`
- **Engine:** PostgreSQL 15
- **Classe:** `db.t3.micro`
- **Armazenamento:** 20 GB gp2
- **Subnet group:** `moodle-db-subnet-group` (subnets privadas em `us-east-1a` e `us-east-1b`)
- **Security Group:** `sg-db`
- **`publicly_accessible`:** `false` — sem IP público
- **`multi_az`:** `false` — sem alta disponibilidade (ambiente de laboratório)
- **`backup_retention_period`:** `0` — backups automáticos desabilitados (reduz tempo de criação)
- **`skip_final_snapshot`:** `true` — permite `terraform destroy` sem erro

---

## Segurança

**Isolamento de rede**
O RDS está em subnets privadas (`10.0.2.0/24` e `10.0.3.0/24`) sem rota para o Internet Gateway. Mesmo que alguém descubra o endpoint do RDS, não consegue conectar diretamente pela internet — a ausência de rota de saída e o `publicly_accessible = false` garantem isso em duas camadas independentes.

**Princípio do menor privilégio nos Security Groups**
O `sg-db` aceita conexões na porta 5432 somente a partir do `sg-app` (referenciado por ID de Security Group, nunca por CIDR). Isso significa que apenas instâncias EC2 com o `sg-app` associado podem conectar ao banco. O SSH na EC2 é restrito ao CIDR do aluno (`/32`), não a `0.0.0.0/0`. Uma variável com validação (`ssh_allowed_cidr != "0.0.0.0/0"`) impede a configuração insegura por engano.

**Gerenciamento de credenciais**
As variáveis `db_username` e `db_password` são declaradas com `sensitive = true` no Terraform, impedindo que apareçam em logs de `plan` e `apply`. Seus valores são fornecidos via `terraform.tfvars` (coberto pelo `.gitignore`) ou variáveis de ambiente `TF_VAR_*`. O arquivo `.env` gerado na EC2 pelo `user_data.sh` recebe `chmod 600`. A senha nunca é impressa no log de boot (`set +x` em volta das linhas que a escrevem).

**Acesso IAM sem criação de recursos**
O Learn Lab bloqueia `aws_iam_role` e `aws_iam_instance_profile`. O `LabInstanceProfile` pré-existente é atribuído diretamente na EC2 (`iam_instance_profile = "LabInstanceProfile"`), sem nenhum bloco `resource "aws_iam_*"` no código.

**Criptografia em repouso**
O volume EBS da EC2 é criado com `encrypted = true` sem custo adicional.

---

## Escalabilidade

**Limitações atuais do ambiente Learn Lab**

A arquitetura atual é adequada para laboratório, mas tem limitações conhecidas: instância EC2 única sem redundância, RDS `single-AZ`, sem balanceador de carga, sem Auto Scaling e sem HTTPS. Uma falha na instância EC2 ou na AZ `us-east-1a` derruba o serviço.

**Como escalar para produção**

| O que mudar | Como mudar no Terraform |
|---|---|
| Alta disponibilidade da EC2 | Substituir `aws_instance` por `aws_autoscaling_group` + `aws_launch_template` |
| Balanceamento de carga | Adicionar `aws_lb` (Application Load Balancer) na frente da EC2 |
| HTTPS | Adicionar `aws_acm_certificate` + listener HTTPS no ALB (requer Route 53 ou DNS externo) |
| RDS Multi-AZ | Alterar `multi_az = true` na `aws_db_instance` |
| Backups do RDS | Aumentar `backup_retention_period` para 7 ou mais dias |
| Estado do Terraform | Configurar backend S3 + DynamoDB para lock de estado em equipe |
| Secrets | Substituir `terraform.tfvars` por `aws_secretsmanager_secret` ou HashiCorp Vault |

---

## Custo Estimado

Estimativa para uso contínuo (730 horas/mês) na região `us-east-1` com instâncias On-Demand.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.micro`, On-Demand, 730h | ~$8,47 |
| RDS PostgreSQL | `db.t3.micro`, 20 GB gp2, 730h | ~$25,92 |
| Armazenamento EBS (EC2) | 20 GB gp3 | ~$1,60 |
| Transferência de dados | ~10 GB saída estimada | ~$0,90 |
| VPC / IGW | Sem custo fixo para IGW; NAT Gateway não utilizado | $0,00 |
| **Total estimado** | | **~$36,89 / mês** |

> No AWS Academy Learner Lab o crédito é limitado e as sessões expiram em ~4 horas. Para o laboratório, o custo real é próximo de zero — os recursos devem ser destruídos com `terraform destroy` ao fim de cada sessão para não consumir créditos desnecessariamente.
>
> Referência: [AWS Pricing Calculator](https://calculator.aws/) — acesse para gerar uma estimativa atualizada e um link compartilhável com os valores exatos.
