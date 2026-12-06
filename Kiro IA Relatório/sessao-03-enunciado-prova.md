# Sessão 03 — Leitura do Enunciado da Prova P2

**Data:** 2026-12-03  
**Tipo:** Leitura / Análise  

---

## Contexto

O usuário compartilhou o enunciado completo da **Prova do Segundo Bimestre — Parte Prática** e pediu que o Kiro apenas o lesse e resumisse, sem executar nenhuma ação.

---

## Ações realizadas

1. **Leitura completa do enunciado** da prova prática de DevOps (Prof. Alexandre da Costa Tavares Jr — UniFAAT ADS 2026.2)
2. **Resumo dos entregáveis**, pesos e pontos de atenção

---

## Resumo do enunciado

**Valor:** 50% da nota da prova (5,0 pontos)  
**Entrega:** Pull Request no repositório da disciplina

### Entregáveis e pesos

| # | Entregável | Peso |
|---|---|---|
| 1 | Ambiente Docker local validado (screenshot) | 15% |
| 2 | Infraestrutura Terraform completa (3 módulos) | 30% |
| 3 | Documento de arquitetura (`docs/architecture-design.md`) ⚠️ eliminatório | 15% |
| 4 | Workflow `terraform-plan.yml` implementado e funcionando | 15% |
| 5 | Kiro Spec (`.kiro/specs/`) + Kiro Workflow (screenshot + descrição) | 15% |
| 6 | Organização, boas práticas, commits semânticos, `pytest` passando | 10% |

### Pontos críticos identificados

- **Eliminatório:** ausência de `docs/architecture-design.md` zera toda a nota da parte prática
- **Entregável 5 (Kiro):** exige Spec com seções Requirements, Design e Tasks + screenshot de Workflow em execução
- **Repositório da disciplina:** recebe **apenas o `entrega.md`** com links — todo código e evidências ficam no fork do `implement_Moodle`
- **Segurança:** nenhuma credencial, `.env`, `.tfstate` ou chave privada nos commits
- **Testes:** `pytest -v` deve passar na pasta `tests/`

### Fluxo de entrega

1. Fork do `implement_Moodle` → todo o desenvolvimento acontece aqui
2. Fork do repositório da disciplina → criar `entregas/provaSegundoBi/SEU-RA/entrega.md` com links
3. Abrir PR com título `[Prova P2] RA: SEU-RA - SEU NOME`

---

## Observações

O **Entregável 5** é diretamente relacionado ao uso desta ferramenta (Kiro). Esta pasta `Kiro Workflow/` e os relatórios de sessão servem como evidência de uso real e consciente, conforme exigido pelo enunciado.

---

## Arquivos afetados

- Nenhum arquivo criado ou modificado além dos relatórios desta pasta (apenas leitura do enunciado)
