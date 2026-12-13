---
name: enterprise-admin-system
description: >-
  Technology-agnostic, end-to-end engineering playbook for rapidly designing, building,
  verifying, migrating, and operating general-purpose enterprise management and back-office
  systems (ERP, OA, CRM, HR/Finance/Approval/Operations portals). Covers 8 delivery phases
  (Phase 0-7: discovery & stack lock, core infrastructure, master-detail aggregates, workflow & RBAC,
  calculation & snapshots, frontend UX & contracts, concurrency/security acceptance,
  legacy migration & production ops), an evidence-based legacy-rewrite method, a
  battle-tested pitfalls catalog, and two cross-cutting rules: pages explain themselves through
  layout (cut slogans, hint text and secondary labels), and every decision must improve UX, DX
  and AX (agent experience) together without breaking anything.
  Use this skill whenever the user wants to build a new enterprise/admin/back-office management
  system from scratch, modernize or rewrite a legacy internal business system, design RBAC/data-scope/
  approval/config/settlement modules, or review and harden an existing management system
  regardless of programming language, framework, or database stack.
---

# 通用企业管理系统快速开发指南（全周期 · 跨技术栈）

本 Skill 面向**任意技术栈**的通用企业管理系统（内部办公、OA、ERP、CRM、人事/财务/审批/运营后台、旧系统重构等），提供从需求定界、架构建模、核心基建、业务开发、真库并发与安全验证，到数据迁移与生产运维的完整方法论与避坑清单。

> **渐进披露使用方式**：本文件提供主流程、阶段门禁与技术栈适配框架；进入具体阶段或模块时，按需阅读 `references/` 下的对应专题手册，避免一次性加载过多无关细节。

---

## 一、核心工程原则（跨技术栈普适）

1. **按真实业务画像做架构，不为假想流量过度设计**
   - 绝大多数企业管理系统的核心难点在于**业务规则复杂度、权限边界严密性、事务一致性与数据可追溯性**，而非互联网级高并发。
   - 默认首选**模块化单体（Modular Monolith）**：进程内强制模块包/目录边界、跨模块仅通过显式公开接口（API/Service Interface）交互、严禁跨模块直查内部表；仅在存在独立扩缩容或异构算力刚需时才拆分微服务。
2. **先锁定技术栈与契约，再写第一行业务代码**
   - 本 Skill 不绑定任何语言、框架或数据库。开工前必须先与用户确认目标技术栈，并将统一接口包络、错误码体系、日期/时间/金额/大整数序列化口径、分页与命名约定固化为架构契约文档。
3. **单一真相源（Single Source of Truth）**
   - 核心计算公式全系统只保留一份纯逻辑实现（试算预览、正式落库、批处理、统计报表 100% 复用）。
   - 权限范围、待办列表与写侧审批守卫共享同一套业务谓词，杜绝「列表看得见、点操作却报无权或无数据」。
4. **真库、并发与负面安全测试不可省略，且真库验证必须随阶段进行**
   - 内存数据库、Mock 接口与纯单测会系统性掩盖 SQL 方言、锁语义、序列化类型漂移、空值语义与越权漏洞。
   - **真库联调不是最后一个阶段**：从 Phase 1 起，每个阶段的退出门禁都包含「空库跑通全量迁移 + 关闭 Mock 走查本阶段全部页面」。把真库验证攒到最后，问题会在同一天集中爆发，且很难判断是哪一阶段引入的。
   - 并发双击压测与多角色反向越权矩阵在 Phase 6 做专项验收，但核心写接口在开发时就要带上对应单测。
5. **配置可演进、历史可回溯、迁移不可变**
   - 所有数据库 Schema 变更走不可变版本化迁移；影响历史结果的配置带生效日期与快照；上线切换与备份恢复脚本必须具备幂等性与演练闭环。
6. **页面靠布局说话，不靠文字解释**
   - **砍掉标语、提示文字和次要标签**：页头口号、「本页用于……」说明段落、复述字段名的占位符与帮助文字、每行都一样的状态标签、页面标题 / 面包屑 / 菜单三处重复的同一名称。
   - **页面非得靠这些文字才看得懂，就去改布局**：调整顺序、分组、默认值与控件选型，而不是把文字补回来。
   - 只保留随状态变化、用户无法从布局推出的信息：校验错误、禁用原因、空状态的下一步操作、不可逆或涉钱操作的影响面。详见 [03 文档 §四](./references/03-frontend-ux-and-contracts.md)。
7. **每个决定都同时提升 UX、DX 和 AX，而且不能弄坏任何东西**
   - **UX**（用户体验）：业务人员少读字、少记码、更快完成任务。**DX**（开发者体验）：少一份要翻译和维护的文案、少一处会过期的说明，规则沉淀进组件与契约而不是散在各页面。**AX**（智能体体验）：AI 编码助手、浏览器 / 测试智能体和调用接口的 Agent 能靠语义化结构（角色、可访问名称、统一契约与错误码）直接理解和操作系统，不必从装饰性文字里猜。
   - 只改善其中一方、让另一方变差的方案不算完成，换方案。
   - 「不弄坏」要有证据：改之前查清谁依赖被改的东西（测试与智能体的文本定位、i18n key、快照、文档截图、接口调用方），先迁移依赖再动手；改完跑本阶段门禁。

---

## 二、Phase 0：快速启动与技术栈适配

接到新系统建设或重构需求时，先完成以下两项输入对齐（用户未指定项给出推荐默认值并确认）：

### 2.1 必须先区分的两类决策

- **阻塞开工项（必须先拍板）**：组织/用户与多角色权限模型、核心涉钱/核心台账计算口径、是否承接旧系统历史数据及冲突策略、部署拓扑（单机容器/云托管/内网）与合规红线。
- **非阻塞项（可配置化推进）**：具体费率/阈值/审批节点/字典项/开关策略——将其抽象为后台可维护配置，先行开发，不阻塞主干进度。
- **若为旧系统重构，先列三张清单**：**必须带走**（经生产验证的业务规则与数据资产）、**必须修正**（旧系统并发/权限/硬编码/数据模型缺陷）、**必须丢掉**（旧平台历史技术包袱）。
- **若为旧系统重构，业务规则一律「有依据才实现」**：需求/规格文档会写错、会漏写，每条规则都要注明依据（旧系统源码对象名，或生产数据的聚合统计结果），查不到就标「待确认」并先做不依赖它的部分，**绝不凭常识补一条规则**。配置值只认生产环境，开发/测试环境的值只能作比对。详见 [06-旧系统重构与 AI 协作](./references/06-legacy-rewrite-and-ai-collaboration.md)。
- **账号与人员身份的关系必须在开工前拍板**：登录名是否就是员工号/工号、纯系统账号（如 `admin`）是否允许不关联人员、一人能否多账号。这个决定会贯穿认证、数据权限（「本人」如何判定）、审批人解析与历史数据迁移，后改代价极高。

### 2.2 技术栈适配映射表（任意替换，保持抽象等价）

确认用户偏好的技术栈后，将本 Skill 的通用能力一一映射到具体实现：

| 通用能力 | 常见可选技术栈示例（可任意替换） | 本 Skill 强制对齐的抽象要求 |
| --- | --- | --- |
| 后端运行时与框架 | Java (Spring Boot) / Go (Gin/Fiber) / Node.js (NestJS/Fastify) / Python (FastAPI/Django) / .NET | 分层清晰、支持声明式事务、方法/路由级鉴权与统一异常拦截 |
| 前端框架与组件库 | React (AntD/shadcn/MUI) / Vue 3 (Element Plus/Naive UI) / Angular / Next.js / Nuxt | 严格类型检查、路由权限守卫、统一请求拦截、统一设计 Token 与组件规范 |
| 主关系型数据库 | PostgreSQL / MySQL / SQL Server / Oracle | ACID 事务、`DECIMAL/NUMERIC` 精确十进制、行锁或咨询锁、部分/条件唯一索引 |
| 数据库迁移工具 | Flyway / Liquibase / Prisma Migrate / Alembic / Goose / TypeORM | 版本递增、已发布脚本不可变、支持空库一键初始化与老库增量升级 |
| 定时任务防重锁 | ShedLock / Redis 分布式锁 / DB 租约锁 / Quartz Cluster | 多实例或重启场景下同一批处理不可并发重入，锁表纳入版本迁移 |
| 附件/对象存储 | S3 / OSS / COS / MinIO / 本地存储适配器 | 抽象统一存储接口，本地开发可降级磁盘，生产切换对象存储零改业务代码 |
| 自动化测试 | JUnit/Go test/Pytest/Vitest/Jest/Playwright | 支持纯领域单测、真库集成测试、前端组件测试与多角色 HTTP 鉴权测试 |

---

## 三、全生命周期 8 阶段实施路线图（Phase 0-7）

按以下 8 个阶段推进，每个阶段完成「退出门禁」后再进入下一阶段。

> **每个阶段（Phase 1 起）都隐含两条通用门禁**，表中不再重复：
> 1. 在**全新空库**上跑通全量迁移，并在**已有数据的老库**上跑通增量升级；
> 2. 启动真实后端 + **禁用 Mock** 的前端，逐页打开本阶段新增/改动的页面，核心写链路走通一次「新建 → 回显 → 修改 → 清空某字段 → 删除」。
>
> 本阶段引入的每一张配置表/字典/系统参数，**必须在同一阶段交付维护界面**（见 01 文档 §3.2），不能留到「以后补」。

| 阶段 | 核心目标与交付物 | 必读参考手册 | 退出门禁（Exit Gate） |
| --- | --- | --- | --- |
| **Phase 0**<br>定界与架构锁型 | 完成业务画像、模块边界、技术栈选型、统一 API/错误码/序列化契约文档与阻塞清单确认 | [01-架构与数据建模](./references/01-architecture-and-data-modeling.md) | 架构契约文档落盘；阻塞项有明确结论或已收敛为配置项 |
| **Phase 1**<br>核心基建骨架 | 建库迁移底座、认证与首登改密、RBAC + 行级数据权限框架、三类配置中心、并发安全取号器、审计日志、文件存储适配、调度锁表、前端主题与路由守卫骨架 | [01-架构与数据建模](./references/01-architecture-and-data-modeling.md)<br>[02-权限与审批流](./references/02-auth-rbac-and-workflow.md) | 空库一键跑通全量迁移；登录/改密/权限拦截/基础配置 CRUD 端到端可用 |
| **Phase 2**<br>主数据与核心聚合 | 人员/组织/主档及「主表 + 多明细子表」聚合单据 CRUD、轻量选项接口 `/options`、软删除与名称回显 | [01-架构与数据建模](./references/01-architecture-and-data-modeling.md)<br>[03-前端体验与契约](./references/03-frontend-ux-and-contracts.md) | 明细保存采用就地 Diff 同步（不破坏子记录 ID/外键）；主档支持软删后重用编码 |
| **Phase 3**<br>流程、审批与状态机 | 显式状态机守卫、通用审批流引擎（或签/会签/自动通过/模板安全维护）、审批任务表与待办视图 | [02-权限与审批流](./references/02-auth-rbac-and-workflow.md) | 状态流转与审批任务表一致；列表待办与批量审批口径零矛盾；模板变更不破坏历史外键 |
| **Phase 4**<br>领域计算与台账报表 | 单一计算引擎（预览与落库同源）、计算快照持久化、精确十进制分摊/汇总、周期锁定与导出 | [01-架构与数据建模](./references/01-architecture-and-data-modeling.md) | 预览与落库分毫不差；修改规则后历史单据数值零漂移；导出具备公式注入防护 |
| **Phase 5**<br>前端体验与选择器治理 | 全站统一可搜索选择器替换手工填码、业务列表合理默认筛选与重置语义、表单对齐、工作台与角色自适应导航、全站文字减法（砍标语 / 提示文字 / 次要标签，改布局自解释） | [03-前端体验与契约](./references/03-frontend-ux-and-contracts.md) | 零高频裸码手工输入；默认筛选首行可见且可清空/重置；全站无契约漂移；每页通过「删字测试」（人与只读可访问性树的智能体都能完成主任务） |
| **Phase 6**<br>并发与安全专项验收 | 全站无 Mock 回归走查、模型-表列自动核对、关键写接口并发压测、多角色正/反向 RBAC 矩阵验证 | [04-踩坑总表与验证体系](./references/04-pitfalls-and-verification.md) | 真库全页 200 无 500；5~10 并发写零重复落库；多角色越权 403/404 全拦截 |
| **Phase 7**<br>生产交付与割接运维 | 容器/反代构建、CI 全栈门禁、自动备份与无损恢复演练、证书巡检；旧系统迁移或纸质冷启动 Excel 单事务导入 + 期初建账、零容差多维对账与割接 SOP | [05-迁移割接与生产运维](./references/05-migration-cutover-and-ops.md) | CI 全绿；备份恢复演练 0 差异；对账 0 差异、内部端点外网 404 且本地含真数据预览严格仅监听回环 |

---

## 四、专题参考手册索引（按需阅读）

- **架构边界、配置版本化、快照、取号与数据建模**：[references/01-architecture-and-data-modeling.md](./references/01-architecture-and-data-modeling.md)
- **认证安全、RBAC、行级数据权限、审批流与外部密钥/SSRF 防护**：[references/02-auth-rbac-and-workflow.md](./references/02-auth-rbac-and-workflow.md)
- **前后端契约、序列化陷阱、统一选择器、列表/表单 UX、文字减法与 UI 视觉交互审核闭环**：[references/03-frontend-ux-and-contracts.md](./references/03-frontend-ux-and-contracts.md)
- **真库/真机/CI 高频踩坑总表（55 类）与 4 层验证门禁**：[references/04-pitfalls-and-verification.md](./references/04-pitfalls-and-verification.md)
- **旧系统历史迁移、零容差对账、容器部署、CI 与备份演练**：[references/05-migration-cutover-and-ops.md](./references/05-migration-cutover-and-ops.md)
- **旧系统重构「依据优先」方法、隐私边界、项目记忆文档与多会话协作约定**：[references/06-legacy-rewrite-and-ai-collaboration.md](./references/06-legacy-rewrite-and-ai-collaboration.md)
- **双 AI 编码、10 维极端死角猎杀、独立只读审核通用方法与 Skill 生成蓝图**（有本地 Skill 直接用，无则推荐生成）：[references/07-dual-ai-coding-and-review.md](./references/07-dual-ai-coding-and-review.md)
- **可直接复用的模板与脚本**（架构契约、上线签字清单、越权矩阵、实体-表列核对 SQL）：[assets/](./assets/)

---

## 五、交付前通用红线快查（Quick Gate Checklist）

在任何里程碑或版本合入前，逐条核验以下 20 项红线：

1. **迁移不可变**：严禁修改已提交/已执行的版本迁移脚本；结构或种子调整一律追加新版本幂等迁移。
2. **绝不 `MAX+1` 取号**：所有业务流水号由独立原子序列表生成，并在并发下验证零重号、零死锁。
3. **写操作并发防护**：所有结算、确认、支付、发版、状态终结接口均有事务级锁 + 条件原子更新 + 唯一约束兜底。
4. **精确十进制**：所有金额、税额、比例、配额全链路使用精确十进制，禁用二进制浮点运算。
5. **DataScope 括号安全**：行级权限 SQL 拼装必须用括号隔离原始 `WHERE` 子句，防止原条件含 `OR` 穿透隔离。
6. **待办与审批同口径**：审批列表查询条件与审批执行校验逻辑严格一致，不展示当前人无权审批的单据。
7. **ID、空值与 OpenAPI 契约安全**：OpenAPI Schema 与序列化器同步映射并防嵌套 DTO 同名覆盖；前端禁止用 `typeof id === 'number'` 判别持久化行/树节点，禁止用 `=== null` 判别可能被后端省略的空字段（包括整个 `data`），禁止用 `undefined` 兼作「加载中」标记，分页总数显式转数字。
8. **最小权限基线**：每个业务角色预置最小必要权限，高危权限（账号/角色/系统参数/历史修正）严格隔离，并通过多角色反向越权用例验证。
9. **明细就地同步**：聚合单据保存与流程模板维护均按主键就地增改删，禁止整删重建破坏历史关联。
10. **无 Mock 真库走查**：每个上线版本均通过真实目标数据库 + 禁用 Mock 的前端构建验证，且模型字段与真实库列零拼写差异。
11. **隐私与网络隔离**：本地载入真实业务数据联调时，数据库、后端与前端预览网关必须全部严格绑定 `127.0.0.1`，关闭公开 API 文档与 SQL 明文日志，真实数据绝不进入 Git 或日志。
12. **可备份、可恢复、可回滚**：生产发版前有压缩校验备份，定期在独立临时库跑无损恢复演练；历史迁移割接前清零旧系统在途审批单据。
13. **「清空」必须真的落库**：核对 ORM 的更新策略（很多 ORM 默认跳过 `null` 字段），用户可清空的字段要能写回 `NULL`；前端「默认选项」不得用空字符串冒充 `NULL` 去撞数据库约束。
14. **配置必有维护入口**：任何配置表/字典/系统参数都有界面可维护；涉钱配置走「新增生效版本」，修正历史版本是独立的高危权限。
15. **业务规则有依据**（重构旧系统时）：每条规则可追溯到旧系统源码或生产数据统计，无依据的标「待确认」，不凭常识实现。
16. **布局自解释**：页面没有标语、没有「本页用于……」说明段落、没有复述字段名的提示文字和重复的次要标签；遮住所有说明性文字后，新用户和只读可访问性树的智能体都能完成该页主任务。
17. **UX / DX / AX 同时变好且零破坏**：每项改动都说得出对用户、开发者、智能体各好在哪里；改动前已迁移全部依赖（测试与智能体定位、i18n、快照、接口调用方），改动后本阶段门禁全绿。
18. **空绑定 `1 = 0`、外部凭据隐私与 SSRF 防线**：受限角色未绑定归属对象时强制返回空集；跨范围父单据置空全局汇总金额防侧信道；分页 `sort` 仅认白名单（非法 `400`）；附件回溯主单鉴权且越权返回 `404`；外部 API Key 独立表 AEAD 加密且接口/日志/审计永不输出明文密文，可编辑外调 URL 强制公网 HTTPS + 预检 DNS IP + 禁重定向。
19. **账实同事务、幂等防串单与按阶段迁移**：流水账只插不改（预留 `OPENING`、0 元跳过插流水），建单/编辑勾选已收款须在同事务调用正式入账；不改主键的串行锁优先用 `FOR NO KEY UPDATE` 防外键互锁；幂等键重放必须核对首次提交内容（同键异单 `409`），资金提交断线锁原单重试；迁移按阶段分号段，预置非内置角色仅对新建行授权。
20. **承载边界清晰、发版先备后验**：简单单表用右侧抽屉，含嵌套子表/宽幅对比/打印预览用独立子页，高频主流程优先同页签原路返回；含迁移发版前必做校验备份，以统一运维属主执行部署，上线后只读核验迁移表、索引、新产物哈希与内部端点 `404`。
