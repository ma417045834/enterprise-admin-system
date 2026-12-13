# enterprise-admin-system

一套**跨技术栈、脱离具体业务绑定**的通用企业管理系统（ERP / OA / CRM / 人事 / 财务 / 审批 / 运营后台）全生命周期开发 Skill。

从 Phase 0 需求定界与架构锁型，到核心基建、主从聚合、RBAC 与行级数据权限、通用审批流、单一计算引擎与快照、前后端契约与选择器体验、真库并发与反向越权验证，再到旧系统历史迁移、零容差对账与生产运维闭环，全部以渐进披露结构组织，支持任意后端语言、前端框架与关系型数据库适配。

贯穿全程的两条原则：**页面靠布局说话**（砍掉标语、提示文字和次要标签，看不懂就改布局）；**每个决定都同时提升 UX、DX 和 AX（智能体体验），而且不能弄坏任何东西**。

内容提炼自两个完整上线运维的真实企业管理系统项目（涵盖从商业 ERP 迁到开源技术栈的旧系统重构，以及从纸质单据从零建设、容器化部署与持续迭代的绿地项目），踩坑表里的每一条都在真实数据库、真浏览器或生产发版中出现过。

---

## 目录结构

```text
enterprise-admin-system/
├── SKILL.md                                      # 主入口：核心原则（含 UX/DX/AX）、8 阶段（Phase 0-7）路线图、技术栈适配矩阵与 20 条交付红线
├── README.md                                     # 仓库说明与多端安装方式
├── references/                                   # 按需加载专题手册（渐进披露）
│   ├── 01-architecture-and-data-modeling.md      # 模块化单体边界、按阶段迁移号段、单一计算引擎、配置发版化、只追加流水账、幂等防串单、锁粒度、单位分离与 Diff 同步
│   ├── 02-auth-rbac-and-workflow.md              # 首登改密、令牌即时撤销、RBAC + DataScope（空绑定 1=0 / 侧信道脱敏 / 附件鉴权）、审批流与外部密钥/SSRF/AI 安全
│   ├── 03-frontend-ux-and-contracts.md           # 契约先行、OpenAPI 同名覆盖、统一选择器、抽屉/子页边界、断线重试、并发路由/表格/焦点陷阱、删字测试与 UI 审核闭环
│   ├── 04-pitfalls-and-verification.md           # 55 类真库/真机/CI/运维高频踩坑总表 + 4 层强制验收门禁
│   ├── 05-migration-cutover-and-ops.md           # 旧系统迁移与纸质冷启动割接、零容差对账、存量核账脚本、容器双拓扑部署、备份同快照演练与安全发版 SOP
│   ├── 06-legacy-rewrite-and-ai-collaboration.md # 「有依据才实现」方法、原型双轨纪律、隐私边界、项目记忆文档与多会话协作约定
│   └── 07-dual-ai-coding-and-review.md           # 双 AI 编码、10 维极端死角猎杀、独立只读审核通用方法与专属 Skill 生成蓝图（本地优先、无则引导生成）
└── assets/                                       # 可直接复用的模板与脚本
    ├── architecture-contract-template.md         # 架构契约文档模板（Phase 0 交付物）
    ├── go-live-signoff-template.md               # 上线前业务签字清单模板
    ├── rbac-matrix-template.md                   # 多角色正/反向越权测试矩阵模板
    └── entity-column-check.sql                   # 实体字段与真实库列名核对 SQL（PostgreSQL / MySQL）
```

---

## 安装与使用

### 1. 全局安装（跨项目自动发现）

克隆到所用 Agent 的全局 Skill 目录即可，各 Agent 的路径：

| Agent | 全局 Skill 目录 |
| --- | --- |
| Claude Code | `~/.claude/skills/enterprise-admin-system` |
| Codex CLI | `~/.codex/skills/enterprise-admin-system` |
| Antigravity | `~/.gemini/config/skills/enterprise-admin-system` |
| 项目级（任意 Agent） | `<项目>/.agents/skills/enterprise-admin-system` 或 `<项目>/.claude/skills/enterprise-admin-system` |

以 Claude Code 为例：

```bash
git clone https://github.com/ma417045834/enterprise-admin-system.git ~/.claude/skills/enterprise-admin-system
```

同时用多个 Agent 时，克隆一份、其余目录软链过去，避免多份副本各自过期。

### 2. 日常同步更新

```bash
git -C ~/.claude/skills/enterprise-admin-system pull --ff-only
```

### 3. 触发示例

在任意新项目或存量后台系统对话中直接说明目标与技术栈即可启用：

- 「使用 `enterprise-admin-system` skill，从零规划并开发一套采购与报销管理系统，技术栈用 Go + React + PostgreSQL」
- 「按 `enterprise-admin-system` 指南审查我们现有后台的 RBAC、行级数据权限、并发锁和审批流设计」
- 「参考 `enterprise-admin-system` 设计旧系统历史数据迁移与零容差对账方案」
- 「按 `enterprise-admin-system` 的文字减法与 UX/DX/AX 原则审查这几个页面，砍掉多余的标语和提示，看不懂的地方改布局」
