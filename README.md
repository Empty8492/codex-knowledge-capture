# Knowledge Capture

一个可在不同 Agent 工具中复用的知识沉淀技能：项目内用 `cairn/` 保存持续变化的当前真相，Obsidian 保存经过验证、可长期复用的知识。

它支持项目经验复盘、审查问题防复发、PDF/Word/PPT/表格/Markdown 导入、教材与课程学习笔记、近原文 Markdown 转换、多主机 profile、人工审核与自动毕业模式，以及全局规则文件到 Vault 的受管镜像。

## 核心边界

- 先区分事实、文档主张、推断和待验证项，再生成知识。
- 用户资料使用 `origin_type: user_document`；运行经验使用 `origin_type: agent_runtime`，并由 `source` 标明具体 Agent。
- 新安装默认 `explicit_only`：先展示候选，用户确认后才写入 Obsidian。
- 任务末审查子 Agent 发现问题时可以自动触发复盘，但人工审核模式下不会越权写入 Vault。
- 不覆盖已有笔记，不修改 `.obsidian`，不保存密码、Token、Cookie、私钥或秘密连接串。
- 新笔记使用稳定主题文件名；日期只放在 YAML `created`、`updated`。

## 仓库结构

```text
skills/knowledge-capture/
├── SKILL.md
├── agents/
├── assets/
│   ├── note-template.md
│   ├── note-templates/
│   └── project/
├── references/
└── scripts/
    ├── resolve-vault.ps1
    ├── sync-rules-mirror.ps1
    └── register-rules-sync.ps1
docs/
├── usage.md
└── templates.md
tests/
```

## 快速开始

### 1. 克隆仓库

```powershell
git clone https://github.com/Empty8492/knowledge-capture.git
Set-Location .\knowledge-capture
```

### 2. 安装技能

把 `skills/knowledge-capture` 复制到你的 Agent 工具能够发现的技能目录，最终目录名保持为 `knowledge-capture`：

```text
<AGENT_SKILLS_DIR>/knowledge-capture/SKILL.md
```

不同工具的技能目录和加载方式不同；如果工具支持项目级技能，也可以只安装到当前项目。安装后让工具重新加载技能。

### 3. 创建机器配置

Windows：

```powershell
New-Item -ItemType Directory `
  "$env:USERPROFILE\.knowledge-capture" -Force

Copy-Item `
  '.\skills\knowledge-capture\assets\machine-config.example.json' `
  "$env:USERPROFILE\.knowledge-capture\knowledge-capture.json"
```

编辑配置，把 `vaultPath` 和 `sourceRoots` 改为本机真实路径。Vault 必须已由 Obsidian 初始化并包含 `.obsidian`。

也可以设置：

```powershell
[Environment]::SetEnvironmentVariable(
  'KNOWLEDGE_CAPTURE_CONFIG',
  'D:\Config\knowledge-capture.json',
  'User')
```

配置查找顺序、字段和多 profile 规则见 [配置说明](skills/knowledge-capture/references/configuration.md)。

### 4. 验证配置

```powershell
& '.\skills\knowledge-capture\scripts\resolve-vault.ps1' `
  -Profile default
```

确认输出中的 `vaultPath`、`obsidianWriteMode`、`contentPaths`、`sourceRoots` 和 `rulesMirrorPath` 正确。

### 5. 加入持久规则

按需要把以下片段最小化合并到现有 `AGENTS.md`，不要覆盖原规则：

- 全局复盘：[global-AGENTS-snippet.md](skills/knowledge-capture/assets/global-AGENTS-snippet.md)
- 单项目复盘：[project/AGENTS-snippet.md](skills/knowledge-capture/assets/project/AGENTS-snippet.md)

全局规则适合所有项目共用；项目规则只在该项目中生效。默认的 `explicit_only` 仍要求人工确认后才能写入 Obsidian。

### 6. 第一次调用

```text
$knowledge-capture 初始化当前项目知识
```

或直接处理资料：

```text
$knowledge-capture 把这批 PDF 和 Word 提炼成知识候选，先给我审核，不要立即写入。
```

```text
$knowledge-capture 把这份手册近原文转换成 Markdown，保留章节、表格和图位说明。
```

## 默认分类

默认一级目录统一使用 `编号_English_中文` 命名；英文由多个词组成时用下划线连接。

| 目录 | 内容 |
|---|---|
| `00_Inbox_收集箱` | 尚未审核或暂时无法分类的候选 |
| `01_Dashboard_仪表盘` | 导航、索引和知识库状态说明 |
| `02_Projects_项目资料` | 项目背景、产品说明、使用手册、交接和连续性 |
| `03_Technical_技术资料` | API、数据库、协议、实现、Docker、部署和运维 |
| `04_Learning_学习资料` | 标准、教材、课程、书籍、概念和复习笔记 |
| `05_Business_业务知识` | 业务域、规则、指标口径、数据保留和产品约束 |
| `06_Troubleshooting_故障案例` | 症状、根因、排查、修复和防复发 |
| `07_Decisions_决策方案` | 架构、技术选型、重要取舍和已排除方案 |
| `08_AI_Workflows_AI与工作流` | Agent、Obsidian、Git、知识管理和协作流程 |

这些路径可在 profile 的 `contentPaths` 中调整。来源不通过目录区分，而通过 YAML 的 `origin_type`、`source`、`capture_mode`、`source_paths` 区分。

## 写入模式

```json
{
  "writeMode": "explicit_only"
}
```

- `explicit_only`：先给出候选，用户确认后写入；推荐默认值。
- `automatic_after_substantive_work`：实质性任务结束时自动写入合格且有实质新增的知识。
- `disabled`：只读检索，不写入 Obsidian。

自动模式不是后台文件监听，也不会把所有日志复制进 Vault。它仍要求 Agent 实际执行规则、证据充分、内容可复用且通过去重。

## 11 种知识模板

所有笔记共享基础 YAML 和正文起点，再组合一个主模板：

1. 故障排查 `troubleshooting.md`
2. 决策方案 `decision.md`
3. 数据/API 契约 `data-api-contract.md`
4. 运维部署 `operations.md`
5. 项目交接 `project-handoff.md`
6. 代码命令 `code-command.md`
7. 教材/课程/书籍学习 `learning-concept.md`
8. 业务域与规则 `business-domain.md`
9. Agent 与协作工作流 `agent-workflow.md`
10. 来源资料提炼 `source-digest.md`
11. 近原文 Markdown 转换 `source-conversion.md`

每个模板的适用场景、章节和选择示例见 [模板说明](docs/templates.md)。文件导入、人工审核、项目初始化和常见问题见 [逐步使用指南](docs/usage.md)。

## 同步全局规则到知识库

在 profile 设置 `rulesMirrorPath` 后，先运行一次：

```powershell
& '.\skills\knowledge-capture\scripts\sync-rules-mirror.ps1' `
  -SourcePath '<GLOBAL_RULES_FILE>' `
  -Profile default
```

再按需注册每分钟兜底任务：

```powershell
& '.\skills\knowledge-capture\scripts\register-rules-sync.ps1' `
  -SourcePath '<GLOBAL_RULES_FILE>' `
  -TaskName 'KnowledgeCapture-SyncRules' `
  -IntervalMinutes 1
```

源规则是唯一真相；Vault 镜像只读。脚本只在 SHA-256 变化时更新配置指定的镜像文件。

## 测试

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\tests\resolve-vault.tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\tests\sync-rules-mirror.tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\tests\template-routing.tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\tests\skill-contract.tests.ps1
```

## 隐私与安全

仓库不包含任何本机配置、Vault 内容、个人路径或凭据。机器差异只放在本地 `knowledge-capture.json`。导入内部资料前应确认授权、保密级别和脱敏边界；近原文转换也不会保留秘密值。

## 致谢

项目知识生命周期受 [Project Cairn](https://github.com/iBlinkQ/project-cairn) 启发，详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## License

[MIT](LICENSE)
