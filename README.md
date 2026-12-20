# enterprise-admin-system

面向 ERP、OA、CRM、物流和审批后台的跨技术栈开发技能。最初整理自多智能体协调开发的经验，涵盖新系统规划、存量改造、上线验收和数据迁移。

从 [SKILL.md](SKILL.md) 开始，按任务选读专题。局部修改聚焦实际影响范围。新建系统或组织整体验收时，使用 [8 个阶段与 22 项交付检查](references/lifecycle.md)。

## 按任务查阅

| 任务 | 参考内容 |
| --- | --- |
| [架构与数据建模](references/01-architecture-and-data-modeling.md) | 模块边界、计算快照、缓存一致性、敏感审计、通知投递、幂等与冲正 |
| [权限与审批](references/02-auth-rbac-and-workflow.md) | RBAC、任务与单据范围、审批状态机、外部凭据与辅助建单 |
| [前端与接口契约](references/03-frontend-ux-and-contracts.md) | 多入口验收、表格和表单、可访问性、序列化、切页和断线核对 |
| [故障案例与验证](references/04-pitfalls-and-verification.md) | 63 个案例，覆盖数据库、并发、权限、浏览器与部署问题 |
| [数据迁移与运维](references/05-migration-cutover-and-ops.md) | 源数据完整性、切换、对账、备份、独立恢复与发版 |
| [旧系统重构](references/06-legacy-rewrite-and-ai-collaboration.md) | 业务依据、原型与文档分工、并行环境隔离、隐私边界与风险分级 |
| [专项协作](references/07-dual-ai-coding-and-review.md) | 按需使用双模型编码、独立只读复审及边界条件检查 |

界面优先靠布局表达任务，删掉重复说明，保留错误原因、不可逆操作的影响和可访问名称。修改时兼顾用户体验、开发维护和自动化操作，先迁移依赖旧文案的测试与定位方式。

可复用的材料包括 [架构契约](assets/architecture-contract-template.md)、[权限测试矩阵](assets/rbac-matrix-template.md)、[上线签字清单](assets/go-live-signoff-template.md) 和 [实体与数据库列核对 SQL](assets/entity-column-check.sql)。

## 安装与更新

将仓库克隆到客户端的技能目录。下例适用于首次安装，目标位置应为空。

```sh
git clone https://github.com/ma417045834/enterprise-admin-system.git ~/.claude/skills/enterprise-admin-system
```

| 客户端 | 个人技能路径 |
| --- | --- |
| Claude Code | `~/.claude/skills/enterprise-admin-system` |
| Codex | `~/.codex/skills/enterprise-admin-system` |
| Antigravity | `~/.gemini/config/skills/enterprise-admin-system` |

多个客户端可以共用一个 Git 工作目录。在各客户端支持的路径建立入口，并检查技能是否被发现、参考文件能否读取。使用硬链接时，更新后需确认链接仍指向同一文件。仅在实际工作目录内执行更新。

```sh
git status --short
git pull --ff-only
```

## 使用示例

- 用 enterprise-admin-system 规划采购报销后台，列出建模前需要明确的业务决策。
- 检查付款流程在提交后断网、用户重试和回执延迟时是否会重复记账。
- 评审现有后台的权限范围、审批流程和操作体验，给出可复现的验证用例。
