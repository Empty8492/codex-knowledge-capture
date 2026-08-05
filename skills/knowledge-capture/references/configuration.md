# Knowledge Capture 多主机配置

把可复用工作流留在技能中，把每台机器不同的 Obsidian 路径留在 Codex Home。不得把某台主机的绝对 Vault 路径写进技能模板或项目仓库。

## 配置位置

机器配置固定为 `<CODEX_HOME>/knowledge-capture.json`。若没有设置 `CODEX_HOME`，Codex Home 默认为用户目录下的 `.codex`：

- Windows：`%USERPROFILE%\.codex\knowledge-capture.json`
- macOS/Linux：`~/.codex/knowledge-capture.json`

从 [../assets/machine-config.example.json](../assets/machine-config.example.json) 复制结构，每台主机只修改自己的 `vaultPath`。配置支持多个 profile；`activeProfile` 是没有项目覆盖时的默认值。

```json
{
  "version": 1,
  "activeProfile": "default",
  "profiles": {
    "default": {
      "vaultPath": "D:\\Obsidian\\YourVault",
      "inboxPath": "00_Inbox_收集箱",
      "indexPath": "01_Dashboard_仪表盘/Lenx 知识库导航.md",
      "writeMode": "automatic_after_substantive_work"
    }
  }
}
```

`vaultPath` 必须是当前主机的绝对路径；`inboxPath` 和 `indexPath` 必须是 Vault 内的相对路径，不能包含逃逸到 Vault 外部的 `..`。

`writeMode` 支持三种值：

| 值 | 行为 |
|---|---|
| `automatic_after_substantive_work` | 每个实质性 Codex 任务收尾时，自动写入通过毕业门槛的新知识；没有合格候选时不写。 |
| `explicit_only` | 只有用户明确调用 `$knowledge-capture` 或要求写入知识库时才写。 |
| `disabled` | 禁止该 profile 的 Obsidian 写入，但仍可只读检索。 |

缺省 `writeMode` 时按 `explicit_only` 处理，兼容旧配置。自动模式还必须由全局或项目 `AGENTS.md` 的任务后规则触发；配置本身不会启动后台进程。需要跨项目自动生效时，把 [../assets/global-AGENTS-snippet.md](../assets/global-AGENTS-snippet.md) 合并到 Codex Home 的 `AGENTS.md`。

## 解析顺序

1. 用户在当前请求中明确指定 Vault 时，本次任务使用该路径；除非用户明确要求设为默认，否则不改机器配置。
2. 项目存在 `.cairn/config.yaml` 且设置 `graduation.profile` 时，使用该 profile。
3. 项目没有 profile 时，使用机器配置的 `activeProfile`。
4. 旧项目若仍有 `graduation.vault`，只把它视为待迁移的兼容值；验证后改成 profile，不为新项目生成绝对路径。
5. 配置缺失、profile 不存在、Vault 不可访问或 `.obsidian` 缺失时，停止 Obsidian 搜索/写入并向用户报告；不得猜测路径或退回硬编码目录。

在 Windows 上优先运行：

```powershell
& '<SKILL_DIR>\scripts\resolve-vault.ps1' -Profile 'default'
```

脚本只读配置并返回解析后的 JSON，不修改 Vault。任何搜索、链接校验或写入都必须使用脚本返回的 `vaultPath`、`inboxPath`、`indexPath` 和 `obsidianWriteMode`。

## 项目层与 Obsidian 层

- `cairn/` 属于项目仓库，用于自动保存高频变化的项目当前真相；它不会整批复制到 Obsidian，也不会因 Vault 暂时离线而停止维护。
- Obsidian 只接收已经验证、能跨项目复用且满足当前 `writeMode` 授权的知识；自动模式不等于把所有项目日志同步到 Vault。
- `cairn/Cited.md` 使用 `vault:<profile>/<relative-path>` 记录可移植指针，不保存某台主机的绝对 Vault 路径。

## 另一台主机

1. 把技能目录复制或同步到 `<CODEX_HOME>/skills/knowledge-capture`。
2. 在该主机创建 `<CODEX_HOME>/knowledge-capture.json`，将同一个 profile 映射到该主机实际 Vault 路径，并选择 `writeMode`。
3. 项目仓库保留 `.cairn/config.yaml` 中的 profile 名称，无须修改项目文件。
4. 若希望所有项目自动毕业，把全局规则片段合并到 `<CODEX_HOME>/AGENTS.md`；只希望个别项目自动毕业时，仅合并项目规则片段。
5. 运行 `resolve-vault.ps1` 验证，再新建 Codex 任务以重新加载全局和项目 `AGENTS.md`。
