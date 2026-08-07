# Knowledge Capture 多主机配置

可复用工作流留在技能中，每台机器不同的 Vault、资料目录和规则文件路径留在本机配置。不得把个人绝对路径、凭据或 Vault 内容提交到技能仓库。

## 配置发现顺序

未显式传入 `-ConfigPath` 时，[resolve-vault.ps1](../scripts/resolve-vault.ps1) 按以下顺序查找：

1. 环境变量 `KNOWLEDGE_CAPTURE_CONFIG` 指定的完整文件路径。
2. 环境变量 `KNOWLEDGE_CAPTURE_HOME` 下的 `knowledge-capture.json`。
3. 默认路径 `%USERPROFILE%\.knowledge-capture\knowledge-capture.json`。

macOS/Linux 的默认目录对应 `~/.knowledge-capture/knowledge-capture.json`。需要在多个 Agent 工具之间共用时，推荐使用默认目录或设置 `KNOWLEDGE_CAPTURE_CONFIG`，不要把配置绑定到某一个工具的安装目录。

## 完整配置示例

从 [machine-config.example.json](../assets/machine-config.example.json) 复制：

```json
{
  "version": 1,
  "activeProfile": "default",
  "profiles": {
    "default": {
      "vaultPath": "D:\\Obsidian\\YourVault",
      "inboxPath": "00_Inbox_收集箱",
      "indexPath": "01_Dashboard_仪表盘/知识库导航.md",
      "writeMode": "explicit_only",
      "sourceRoots": [
        "D:\\Documents"
      ],
      "contentPaths": {
        "project": "02_Projects_项目资料",
        "technical": "03_Technical_技术资料",
        "learning": "04_Learning_学习资料",
        "business": "05_Business_业务知识",
        "troubleshooting": "06_Troubleshooting_故障案例",
        "decision": "07_Decisions_决策方案",
        "agentWorkflow": "08_AI_Workflows_AI与工作流"
      },
      "rulesMirrorPath": "08_AI_Workflows_AI与工作流/全局 AGENTS.md"
    }
  }
}
```

## 字段说明

| 字段 | 必需 | 含义 |
|---|---|---|
| `version` | 是 | 当前仅支持 `1` |
| `activeProfile` | 是 | 项目没有覆盖时使用的默认 profile |
| `vaultPath` | 是 | 当前主机的绝对 Vault 路径；目录必须存在并包含 `.obsidian` |
| `inboxPath` | 是 | Vault 内的相对收集箱路径 |
| `indexPath` | 是 | Vault 内的相对导航文件路径 |
| `writeMode` | 否 | Obsidian 写入授权模式；缺省为 `explicit_only` |
| `sourceRoots` | 否 | 本机常用资料根目录的绝对路径列表，便于校验来源是否迁移 |
| `contentPaths` | 否 | 七类用途目录映射；缺少键时使用技能默认值 |
| `rulesMirrorPath` | 否 | 全局规则在 Vault 内的受管镜像相对路径 |

`inboxPath`、`indexPath`、`contentPaths.*` 和 `rulesMirrorPath` 必须是 Vault 内相对路径，不能使用绝对路径，也不能通过 `..` 逃逸到 Vault 外。

## 写入模式

| 值 | 行为 |
|---|---|
| `explicit_only` | 先展示候选，只有用户明确调用技能、要求写入或确认候选后才写；新配置默认值 |
| `automatic_after_substantive_work` | 实质性任务收尾时自动写入通过毕业门槛且有实质新增的知识 |
| `disabled` | 禁止 Obsidian 写入，但可只读检索和维护已授权的项目层知识 |

配置本身不会启动后台进程。自动模式仍需要全局或项目 `AGENTS.md` 实际触发知识复盘；它不等于监控所有文件或把项目日志全量同步到 Vault。

`explicit_only` 下，任务末审查子 Agent 发现并核实问题时可以自动形成知识候选、更新已启用的项目 `cairn/`，但不能未经用户确认写入 Obsidian。

## Profile 解析顺序

1. 用户在当前请求中明确指定 profile 或 Vault 时，本次任务优先使用；除非用户要求设为默认，否则不改机器配置。
2. 项目存在 `.cairn/config.yaml` 且设置 `graduation.profile` 时，使用该 profile。
3. 项目没有覆盖时，使用机器配置的 `activeProfile`。
4. 配置缺失、profile 不存在、Vault 不可访问或 `.obsidian` 缺失时，停止 Obsidian 操作并报告；不得猜测路径或退回旧主机的硬编码目录。

## 验证配置

Windows：

```powershell
& '<SKILL_DIR>\scripts\resolve-vault.ps1' -Profile default
```

或显式指定配置：

```powershell
& '<SKILL_DIR>\scripts\resolve-vault.ps1' `
  -ConfigPath "$env:USERPROFILE\.knowledge-capture\knowledge-capture.json"
```

检查输出中的：

- `vaultPath` 是否为真实 Vault；
- `obsidianWriteMode` 是否符合预期；
- `contentPaths` 七个目录是否都位于 Vault 内；
- `sourceRoots` 是否指向当前资料位置；
- `rulesMirrorPath` 是否为预期镜像文件。

任何搜索、链接校验或写入都必须使用解析结果，不直接拼接历史绝对路径。

## 全局规则镜像

先在 profile 配置 `rulesMirrorPath`，再手动同步一次：

```powershell
& '<SKILL_DIR>\scripts\sync-rules-mirror.ps1' `
  -SourcePath '<GLOBAL_RULES_FILE>' `
  -Profile default
```

脚本只在 SHA-256 不一致时原子更新受管镜像，输出 `created`、`updated` 或 `unchanged`。它不会修改源规则，也不会编辑 `.obsidian`。

需要定时兜底时注册每分钟任务：

```powershell
& '<SKILL_DIR>\scripts\register-rules-sync.ps1' `
  -SourcePath '<GLOBAL_RULES_FILE>' `
  -TaskName 'KnowledgeCapture-SyncRules' `
  -IntervalMinutes 1
```

源规则仍是唯一真相；Vault 镜像只读。移动盘离线时同步失败但不回滚源文件，后续计划任务会再次尝试。

## 项目层与 Obsidian 层

- `cairn/` 属于项目仓库，保存高频变化的当前真相；它不会整批复制到 Obsidian，也不依赖 Vault 始终在线。
- Obsidian 只接收满足授权、证据、复用、抽象和可追溯要求的长期知识。
- `cairn/Cited.md` 使用 `vault:<profile>/<relative-path>` 保存可移植指针，不记录某台主机的绝对 Vault 路径。

## 换一台机器

1. 把 `skills/knowledge-capture` 安装到新工具可识别的技能目录。
2. 在新机器创建 `.knowledge-capture/knowledge-capture.json`。
3. 把同一个 profile 的 `vaultPath`、`sourceRoots` 改为新机器实际路径。
4. 项目 `.cairn/config.yaml` 保留 profile 名称，不写主机绝对路径。
5. 运行 `resolve-vault.ps1` 验证，再让 Agent 重新加载技能和 `AGENTS.md`。
