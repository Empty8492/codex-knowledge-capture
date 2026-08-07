## 知识沉淀与审查复盘

- 涉及历史项目、业务规则、既有技术方案、故障、数据结构或旧决策时，先按主题关键词搜索当前项目 `cairn/*.md`；需要跨项目经验时，再按 Knowledge Capture 机器 profile 搜索 Obsidian。
- Obsidian 写入服从当前 profile 的 `writeMode`：`explicit_only` 先展示候选并等待用户确认；`automatic_after_substantive_work` 只自动写入通过毕业门槛且有实质新增的知识；`disabled` 不写。
- 如果任务完成后的审查或评审子 Agent 发现问题，主 Agent 必须回到代码、测试、配置、运行结果或用户确认核实。成立且有复用或防复发价值时，自动调用 `knowledge-capture` 做知识复盘；`explicit_only` 下只能展示 Obsidian 候选，不得直接写入。
- 只保留已验证、可复用、已抽象、可追溯的结论。普通问答、临时编辑、聊天流水、未验证推测、重复结论和秘密值不写入。
- 项目启用 `cairn/` 时先维护项目当前真相；子 Agent 默认只返回发现和证据，由主 Agent 统一去重和写入。
- 配置缺失、Vault 不可访问或 `.obsidian` 缺失时不猜测路径；不阻塞主要任务，但应报告并保留项目层候选。

## 全局规则镜像（可选）

- 如果 profile 配置了 `rulesMirrorPath`，全局规则源文件是唯一真相，Vault 内镜像只读。
- 修改源规则后立即运行 `sync-rules-mirror.ps1` 并核对 SHA-256；可用 `register-rules-sync.ps1` 注册每分钟兜底同步。
- 镜像是用户明确授权的受管文件；除它之外不得覆盖已有笔记或修改 `.obsidian`。
