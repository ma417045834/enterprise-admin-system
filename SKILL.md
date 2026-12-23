---
name: enterprise-admin-system
description: "企业管理后台、ERP、OA、TMS 的开发、改造和评审。用于多角色界面、审批与数据权限、结算防重、旧系统迁移和上线验收。不用于纯营销官网、展示页或与企业管理流程无关的应用。"
---

# 企业管理系统

先确认用户要完成的业务动作、操作者、数据范围与交付边界。沿用项目技术栈、设计系统和已确认的制度。局部改动只追踪相关入口及共享逻辑。处理不确定规则时标明依据与待确认项，先做无依赖的部分。分析、试答和清单本身不授予写库、外发、安装或上线权限。

**判断优先级**　必须（MUST）是适用场景下要守住的业务结果、授权边界与已确认契约。建议（SHOULD）给出常用做法，可用等效方案并说明如何验证。示例（EXAMPLE）只演示一种实现。文中的技术栈、路径、次数、工具和业务样例均按此理解。项目规则冲突时说明影响，不能自行决定审批、金额或历史处置口径。

## 按任务定位

先按下表定位一处，按标题检索相关段落。出现相邻风险时再扩展，避免整库通读。

| 当前任务 | 先查 | 重点核验 |
| --- | --- | --- |
| 界面、原型、表单 | [03](references/03-frontend-ux-and-contracts.md) §3.1–3.3、§五。改文案看 §四，选组件看 §六 | 先验身份、入口、可见区块和请求，再查对齐、窄屏、键盘和禁用原因 |
| 接口、编辑、重试 | [03](references/03-frontend-ux-and-contracts.md) §1.2、§3.4，[01](references/01-architecture-and-data-modeling.md) §3.8、§3.11 | 缺失与清空按契约区分。结果不明先核对原单和业务效果 |
| 角色、审批、附件 | [02](references/02-auth-rbac-and-workflow.md) §2.1–3.4 与[权限矩阵](assets/rbac-matrix-template.md) | 有效任务和业务授权共同限定范围。写入重验资格，自动审批须有制度依据 |
| 外部服务与 AI 建单 | [02 §四](references/02-auth-rbac-and-workflow.md) | API Key 保管与脱敏、外调地址校验、数据最小化和草稿复核 |
| 建模、计价、结算 | [01](references/01-architecture-and-data-modeling.md) §二、§3.1–3.5、§3.9–3.12 | 金额精确、历史可追溯、重复操作只生效一次、截止后仍有合规处理路径 |
| 旧系统与割接 | [06](references/06-legacy-rewrite-and-ai-collaboration.md) §一至三，[05](references/05-migration-cutover-and-ops.md) §一、[割接签字清单](assets/go-live-signoff-template.md)。部署与恢复看 §二 | 源清单与冻结时点独立核对，保留编码原值，隔离新旧目标，验证恢复 |
| 审查与验证 | [04](references/04-pitfalls-and-verification.md) 按症状选 A–J，按风险选 Gate 1–4。查表结构用[列映射 SQL](assets/entity-column-check.sql) | 覆盖失败和相反场景。涉及事务时用同型隔离环境验证，说明证据和未测边界 |

已有独立的脱敏 CSV 时，用 [scripts/check_evidence.py](scripts/check_evidence.py) 的 `rbac` 核对权限矩阵，`migration` 核对导出清单。见[输入格式](README.md#离线核对)。结果仅说明两份记录是否一致。

新项目规划或整体验收再查[阶段清单](references/lifecycle.md)与[契约模板](assets/architecture-contract-template.md)。只在用户明确要求双模型编码、独立复审或制作本地协作工具时查[专项协作](references/07-dual-ai-coding-and-review.md)。真实业务数据仅在获授权的隔离环境内使用，不进入版本库、日志或试题。
