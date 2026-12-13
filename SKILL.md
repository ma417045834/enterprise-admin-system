---
name: enterprise-admin-system
description: "企业管理后台、物流运输管理系统（TMS）、ERP 或 OA 的新建、改造与评审。适用于后台界面、数据权限、审批、结算、迁移和上线验证。"
---

# 企业管理系统

沿用当前项目的业务依据、技术栈和契约。新系统先界定角色、数据范围和关键操作。存量改动聚焦受影响的流程和相邻入口，不自动启动全周期交付、多人协作或部署。

- 界面优先靠布局说明任务。去掉标语、重复标签和解释性提示，保留错误、禁用原因、空状态操作、不可逆或涉钱影响。图标需可访问名称。删文案前把相关测试和智能体定位迁至角色与可访问名称。检查用户操作、开发维护和自动化使用都得到改善，回归原路径。见 [前端和契约](references/03-frontend-ux-and-contracts.md)。
- 权限按最小范围，未绑定须拒绝或返回空集。列表、详情、汇总、附件、导出和写入使用一致的授权条件。审批和状态流转用正反用例验证。见 [权限与流程](references/02-auth-rbac-and-workflow.md)。
- 金额精确表示，预览与落库同源，保存计算快照。重复提交要核对内容，结果不明时保留原请求，核对事务、锁顺序和回滚。见 [架构与建模](references/01-architecture-and-data-modeling.md)。
- 按风险选 [验证用例](references/04-pitfalls-and-verification.md)。涉及资金、并发、权限和迁移时用能验证实际行为的数据与环境，说明未测范围。真实业务数据仅在隔离本地环境使用，不进版本库或日志。
- [旧系统重构](references/06-legacy-rewrite-and-ai-collaboration.md) 要追溯业务依据，缺失规则待确认。[迁移与运维](references/05-migration-cutover-and-ops.md) 关注备份、恢复演练、对账和回滚。模板见 [assets](assets/)。涉及写入或上线时须有对应授权。

新建系统或规划整体验收时可查 [技术选型与阶段清单](references/lifecycle.md)。涉及外部凭据、外调地址与辅助建单时查 [权限与流程第四节](references/02-auth-rbac-and-workflow.md)。仅在用户明确要求双模型编码或独立复审时查 [专项协作](references/07-dual-ai-coding-and-review.md)。项目规则优先，示例不构成实际业务决策。
