# Codex Knowledge Capture

一个面向 Codex 的双层知识沉淀技能：项目内用 `cairn/` 保存持续变化的当前真相，Obsidian 保存已经验证、可跨项目复用的长期知识。

它吸收了 Project Cairn 的项目知识生命周期思想，并增加了本地 Obsidian Vault、多主机 profile、中文分类 Inbox 和可配置的自动毕业模式。

## 核心行为

- 任务前检索项目教训；需要跨项目经验时再检索 Obsidian。
- 实质性任务结束前汇总代码、测试、配置、运行结果和评审发现。
- 项目层持续维护 `cairn/LOG.md`、`ROADMAP.md` 和主题当前真相。
- 只有“已验证、可复用、已抽象、可追溯”的知识才进入 Obsidian。
- 自动模式只在 Codex 执行任务收尾时运行，不是后台守护进程，也不是全量同步。
- 不覆盖已有笔记，不修改 `.obsidian`，没有实质新增时不制造重复草稿。

## 仓库结构

```text
skills/knowledge-capture/
├── SKILL.md
├── agents/openai.yaml
├── assets/
├── references/
└── scripts/resolve-vault.ps1
```

## 安装

将 `skills/knowledge-capture` 复制到 Codex Home：

```powershell
git clone https://github.com/Empty8492/codex-knowledge-capture.git
Copy-Item -Recurse -Force `
  '.\codex-knowledge-capture\skills\knowledge-capture' `
  "$env:USERPROFILE\.codex\skills\"
```

复制机器配置示例，并把 Vault 路径改为本机实际位置：

```powershell
Copy-Item `
  "$env:USERPROFILE\.codex\skills\knowledge-capture\assets\machine-config.example.json" `
  "$env:USERPROFILE\.codex\knowledge-capture.json"
```

如果希望所有项目在实质性任务后自动毕业知识，把 `assets/global-AGENTS-snippet.md` 的规则合并进 `%USERPROFILE%\.codex\AGENTS.md`。如果只希望某个项目自动维护，则将 `assets/project/AGENTS-snippet.md` 合并进该项目的 `AGENTS.md`。

新建一个 Codex 任务以重新加载技能和 `AGENTS.md`。

## 写入模式

在 `knowledge-capture.json` 的 profile 中配置：

```json
{
  "writeMode": "automatic_after_substantive_work"
}
```

可选值：

- `automatic_after_substantive_work`：任务形成合格的新知识时自动写入。
- `explicit_only`：只有明确调用 `$knowledge-capture` 或要求沉淀时写入。
- `disabled`：只读检索，不写入 Obsidian。

旧配置没有 `writeMode` 时保持 `explicit_only`，避免升级后意外写入。

## 笔记文件名

新建 Obsidian 笔记使用稳定主题名，不添加日期或时间前缀：

```text
LenxTool 本地计划窗口幂等与崩溃恢复.md
```

创建和更新时间保存在 YAML 的 `created`、`updated` 属性中。同名时使用项目、组件、场景或结论等语义限定词；不使用日期、随机数或无意义序号规避冲突。

升级技能不会自动重命名已有的日期前缀笔记，以免破坏双向链接和外部引用。历史文件名迁移应作为单独任务执行。

## 验证配置

```powershell
& "$env:USERPROFILE\.codex\skills\knowledge-capture\scripts\resolve-vault.ps1" `
  -Profile default
```

输出中的 `obsidianWriteMode` 应与 profile 配置一致。Vault 目录必须存在并包含 `.obsidian`。

## 初始化项目知识层

在目标项目中调用：

```text
$knowledge-capture 初始化当前项目知识
```

技能会按现有文件和规则决定是否创建 `.cairn/config.yaml`、`cairn/LOG.md`、`cairn/ROADMAP.md`，并最小化合并项目 `AGENTS.md`，不会覆盖已有知识文件。

## 测试

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\tests\resolve-vault.tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\tests\skill-contract.tests.ps1
```

技能结构可使用 Codex 自带 `skill-creator` 的 `quick_validate.py` 校验。

## 隐私与边界

仓库不包含任何本机 `knowledge-capture.json`、Vault 内容、个人路径或凭据。机器路径只放在 Codex Home 的本地配置中。自动模式也不会写入密码、API Key、Token、Cookie、私钥或完整秘密连接字符串。

## 致谢

项目知识生命周期受 [Project Cairn](https://github.com/iBlinkQ/project-cairn) 启发。详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## License

[MIT](LICENSE)
