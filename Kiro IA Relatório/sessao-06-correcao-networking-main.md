# Sessão 06 — Correção do modules/networking/main.tf

**Data:** 2026-12-04  
**Tipo:** Correção de Bug  

---

## Contexto

O usuário executou `terraform validate` e recebeu erros de referência a recursos não declarados no módulo `networking`:

```
Error: Reference to undeclared resource
  on modules/networking/main.tf line 12, in resource "aws_security_group" "sg_app":
  vpc_id = aws_vpc.main.id
  A managed resource "aws_vpc" "main" has not been declared in module.networking.

Error: Reference to undeclared resource
  on modules/networking/outputs.tf line 6, in output "vpc_id":
  value = aws_vpc.main.id
  A managed resource "aws_vpc" "main" has not been declared in module.networking.

Error: Reference to undeclared resource
  on modules/networking/outputs.tf line 11, in output "public_subnet_ids":
  value = aws_subnet.public[*].id
  A managed resource "aws_subnet" "public" has not been declared in module.networking.

Error: Reference to undeclared resource
  on modules/networking/outputs.tf line 16, in output "private_subnet_ids":
  value = aws_subnet.private[*].id
  A managed resource "aws_subnet" "private" has not been declared in module.networking.
```

---

## Causa

O arquivo `terraform/modules/networking/main.tf` havia perdido todos os recursos anteriores aos security groups. Estavam ausentes:

- `aws_vpc.main`
- `aws_subnet.public`
- `aws_subnet.private`
- `aws_internet_gateway.main`
- `aws_route_table.public`
- `aws_route_table_association.public`

O arquivo continha apenas os dois security groups (`sg_app` e `sg_db`), que referenciavam `aws_vpc.main` sem que ele estivesse declarado no módulo.

---

## Ação realizada

Restauração completa do `terraform/modules/networking/main.tf` com todos os recursos necessários, mantendo os security groups já existentes no arquivo.

---

## Arquivos afetados

- `terraform/modules/networking/main.tf` — restaurado com conteúdo completo
