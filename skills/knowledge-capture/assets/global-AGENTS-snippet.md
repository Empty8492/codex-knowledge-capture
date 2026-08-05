## 自动知识沉淀

- 每个实质性任务开始前，按主题关键词检索当前项目 `cairn/*.md`；涉及可复用历史方案、故障、业务规则、数据结构或决策时，再按机器 profile 检索 Obsidian。
- 每个实质性任务最终答复前必须使用 `knowledge-capture` 做知识复盘：只保留由代码、测试、配置、运行结果、权威来源或用户确认支持，且在单次任务之外仍有价值的结论。
- 当前项目启用 `cairn/` 时，先更新项目当前真相。随后解析 `<CODEX_HOME>/knowledge-capture.json` 的 profile：`automatic_after_substantive_work` 自动把有实质新增的合格候选写入 Obsidian Inbox；`explicit_only` 等待用户明确授权；`disabled` 不写。
- 自动模式不是全量同步。普通问答、临时编辑、聊天流水、未验证推测、重复结论和秘密值不得写入；不得覆盖现有笔记或修改 `.obsidian`。没有合格候选时明确判断无需写入。
- Obsidian 暂时不可访问时，不阻塞主要任务；保留项目层候选并在最终答复中报告失败原因，不猜测或硬编码 Vault 路径。
