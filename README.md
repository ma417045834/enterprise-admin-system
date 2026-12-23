# enterprise-admin-system

面向 ERP、OA、CRM、物流和审批后台的跨技术栈开发技能。最初整理自多智能体协调开发的经验，涵盖新系统规划、存量改造、上线验收和数据迁移。

从 [SKILL.md](SKILL.md) 开始，按任务选读专题。局部修改聚焦实际影响范围。新建系统或组织整体验收时，按需选用 [8 个阶段与 22 项交付检查](references/lifecycle.md)。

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

## 离线核对

在技能根目录运行，Python 3.9+ 标准库即可。只读本地脱敏文件，不能用实测结果反推期望。相同文件拒绝核对，复制文件也不能证明来源独立。两个子命令均以 `0` 表示本次证据匹配，`1` 表示两份证据有差异，`2` 表示输入错误。不要把输入或结果明细提交到仓库。

### 权限矩阵

```sh
python3 scripts/check_evidence.py rbac expected.csv observed.csv
```

先按[角色与范围矩阵](assets/rbac-matrix-template.md)定义用例，再独立采集响应与实际业务效果。两个 CSV 都按下例填写。每个身份、入口、操作和状态组合使用唯一 `case_id`。可见集合用 `|` 分隔不重复的脱敏标签，空集写 `-`。效果用明确标签表达落库次数或结果，未写入用 `none`。状态码成功也可能因多读字段或副作用不符而失败。

```csv
case_id,status,visible,effect
self,200,row:A|field:name,none
unrelated,403,-,none
approve,200,row:B,approved:1
```

### 导出清单

```sh
python3 scripts/check_evidence.py migration source.csv extracted.csv
```

每份清单只覆盖同一批次和同一冻结时点，时间精确到秒并带时区。表或分片用唯一 `part` 标记。源端计数独立取得，实取计数只能来自完整读完的文件。未找到、不可读或读取中断时保留失败证据，不能生成零记录行冒充空表。逐片计数一致后仍需逐笔核对身份、金额和关联关系。

```csv
batch,frozen_at,part,count
B1,2026-12-01T00:00:00Z,orders:01,7
B1,2026-12-01T00:00:00Z,refunds,0
```

表头及顺序固定，文件使用 UTF-8。标识和标签可用 Unicode 字母和数字（含中文）、下划线、点、冒号或短横线。例如 `角色:A`、`字段:报价`。工具只检查格式和差异，无法识别真实姓名或客户名。请在生成 CSV 前用稳定的匿名代号替换真实身份，两份清单使用同一映射。记录数是无前导零的非负整数。

### PostgreSQL 列映射

[实体列核对模板](assets/entity-column-check.sql)按独立提供的期望清单读元数据。按文件头示例在同一只读事务中设置 `qa.expected_columns`，执行查询后回滚。相对旧模板，期望清单已由内嵌的两列示例改为显式 JSON 数组，必填模式名、表名、列名、数据类型。清单为空、未支持的类型或出现差异行都需复核。未指定的可选属性不在通过范围内。

PostgreSQL 16 的[字符长度](https://www.postgresql.org/docs/16/datatype-character.html)和[数值精度](https://www.postgresql.org/docs/16/datatype-numeric.html)必须为范围内的正整数。数值小数位允许 −1000 到 1000 的整数，可超出精度。清单中的非法维度报告为 invalid_contract，合法但与实际定义不同的值按属性名报告。

额外的检查约束可另查 `pg_constraint` 中对应模式和表的 `contype = 'c'` 条目，以 `pg_get_constraintdef(oid)` 读取定义。其他数据库需要按各自的元数据与类型契约适配。

## 维护与回归

```sh
python3 -B evals/check.py
python3 -B -m unittest discover -s evals -p 'test_*.py'
```

第一条校验题库和评分依据并报告题数，第二条测试本地工具。答复质量按[独立试答与评分流程](evals/README.md)另验。[列映射回归](evals/test_entity_columns.sql)会临时建表并回滚，仅可在已核实的一次性 PostgreSQL 16 测试库中执行，显式指定连接目标和 `ON_ERROR_STOP=1`。共享安装应确保各客户端入口同时能读取 `scripts/` 和 `evals/`。
