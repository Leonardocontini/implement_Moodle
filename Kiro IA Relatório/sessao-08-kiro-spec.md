# Sessão 08 — Adaptação da Kiro Spec para o formato da prova

**Data:** 2026-12-04  
**Tipo:** Documentação — Entregável 5  

---

## Contexto

O enunciado da prova exige uma Kiro Spec em `.kiro/specs/<nome-do-modulo>/` com **três seções obrigatórias**: Requirements, Design e Tasks. A pasta já existia com o arquivo `bugfix.md` (análise de bugs do módulo compute), mas o formato não atendia ao esperado.

---

## Ações realizadas

Mantido o `bugfix.md` original e criados três arquivos novos no formato exigido pela prova, aproveitando o conteúdo já documentado:

| Arquivo criado | Conteúdo |
|----------------|---------|
| `requirements.md` | O que o módulo precisa fazer, recursos a criar, restrições do Learner Lab, requisitos do `user_data.sh`, outputs esperados e tabela de bugs identificados |
| `design.md` | Decisões de arquitetura: AMI via data source, `t3.micro` + swap, `LabInstanceProfile`, credenciais via `templatefile`, proteção de senha no log, heredoc sem aspas, porta 80, disco gp3 |
| `tasks.md` | Lista de tarefas com checkboxes: implementação inicial, script `user_data.sh`, correções de bugs aplicadas e validação — com ao menos uma tarefa marcada como concluída |

---

## Estrutura final da spec

```
.kiro/specs/compute-module-security-fixes/
├── bugfix.md         ← análise original dos bugs (mantido)
├── requirements.md   ← criado: o que o módulo precisa fazer
├── design.md         ← criado: decisões de arquitetura
└── tasks.md          ← criado: lista de tarefas com checkboxes
```

---

## Arquivos afetados

- `.kiro/specs/compute-module-security-fixes/requirements.md` — criado
- `.kiro/specs/compute-module-security-fixes/design.md` — criado
- `.kiro/specs/compute-module-security-fixes/tasks.md` — criado
