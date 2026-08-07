# Knowledge Capture 逐步使用指南

本指南从零开始说明安装、配置、人工审核、项目知识维护、资料导入和规则镜像。建议第一次使用时按顺序完成，不要先开启自动写入。

## 一、先理解两层知识

Knowledge Capture 不把所有内容都塞进 Obsidian：

1. **项目层 `cairn/`** 保存当前项目会持续变化的真相，例如当前焦点、关键决策、根因、防复发规则和进展指针。
2. **Obsidian 层** 保存跨任务或跨项目仍能复用的成熟知识，例如通用故障排查、业务规则、数据契约、操作手册和学习笔记。

项目日志不等于长期知识。只有已验证、可复用、已抽象、可追溯的内容才适合进入 Obsidian。

## 二、准备条件

开始前确认：

- 已安装 Git；Windows 脚本需要 Windows PowerShell 5.1 或 PowerShell 7。
- 已有 Obsidian Vault，且 Vault 根目录包含 `.obsidian`。
- 使用的 Agent 工具能够加载 `SKILL.md` 技能，或允许你在任务中显式提供技能目录。
- 你有权读取来源资料，并明确哪些内容需要脱敏。

## 三、安装技能

### 步骤 1：克隆仓库

```powershell
git clone https://github.com/Empty8492/knowledge-capture.git
Set-Location .\knowledge-capture
```

### 步骤 2：复制技能目录

把下面整个目录复制到工具能识别的技能目录：

```text
skills/knowledge-capture
```

安装后的结构至少应为：

```text
<AGENT_SKILLS_DIR>/knowledge-capture/
├── SKILL.md
├── assets/
├── references/
└── scripts/
```

不要只复制 `SKILL.md`；配置说明、模板和脚本都是运行时依赖。

### 步骤 3：重新加载 Agent 工具

不同工具的加载方式不同。重新打开任务、重新扫描技能目录或按工具说明刷新技能。然后确认 `$knowledge-capture` 可被识别。

## 四、创建机器配置

### 步骤 1：创建通用配置目录

```powershell
New-Item -ItemType Directory `
  "$env:USERPROFILE\.knowledge-capture" -Force
```

### 步骤 2：复制配置示例

```powershell
Copy-Item `
  '.\skills\knowledge-capture\assets\machine-config.example.json' `
  "$env:USERPROFILE\.knowledge-capture\knowledge-capture.json"
```

### 步骤 3：修改本机路径

最少需要修改：

```json
{
  "vaultPath": "D:\\Obsidian\\YourVault",
  "sourceRoots": [
    "D:\\Documents"
  ]
}
```

- `vaultPath` 指向 Vault 根目录，不是某个分类子目录。
- `sourceRoots` 可以放 PDF、Word、PPT、个人笔记等资料根目录；可配置多个。
- 路径中的反斜杠在 JSON 中写成 `\\`。

### 步骤 4：保持人工审核模式

第一次使用建议：

```json
{
  "writeMode": "explicit_only"
}
```

这样 Agent 会先展示候选，只有你确认后才写入 Obsidian。

### 步骤 5：验证配置

```powershell
& '.\skills\knowledge-capture\scripts\resolve-vault.ps1' `
  -Profile default
```

成功输出应包含：

- `vaultPath`：真实 Vault；
- `obsidianWriteMode`：`explicit_only`；
- `contentPaths`：七个用途目录；
- `sourceRoots`：当前资料目录；
- `rulesMirrorPath`：如果需要规则镜像，则为 Vault 内目标文件。

出现以下情况时先修配置，不要继续写入：

- 配置不存在；
- profile 名称不存在；
- Vault 不存在；
- Vault 没有 `.obsidian`；
- 相对路径使用 `..` 逃逸出 Vault。

## 五、建立 Vault 分类

默认分类如下。一级目录统一使用 `编号_English_中文` 命名；英文由多个词组成时用下划线连接：

```text
00_Inbox_收集箱/
01_Dashboard_仪表盘/
02_Projects_项目资料/
03_Technical_技术资料/
04_Learning_学习资料/
05_Business_业务知识/
06_Troubleshooting_故障案例/
07_Decisions_决策方案/
08_AI_Workflows_AI与工作流/
```

技能会在确实需要写入时创建缺少的内容目录，但不会修改 `.obsidian`。建议先在 Obsidian 中确认这些目录符合你的使用习惯。

目录按用途分类，来源通过 YAML 区分：

- `origin_type: user_document`：你的文件或个人笔记；
- `origin_type: agent_runtime`：代码、测试、命令、运行结果或任务复盘；
- `source`：具体资料名或具体 Agent 名称。

因此，同一个 `03_Technical_技术资料` 中可以同时存在你的 Docker 手册和 Agent 验证出的 Docker 故障经验，但来源不会混淆。

## 六、把规则接入 AGENTS.md

### 全局使用

把 [global-AGENTS-snippet.md](../skills/knowledge-capture/assets/global-AGENTS-snippet.md) 的内容最小化合并到全局 `AGENTS.md`。

适用于：

- 多个项目都要检索旧知识；
- 希望审查子 Agent 发现问题后自动触发知识复盘；
- 希望统一执行证据、隐私和人工审核规则。

### 只在一个项目使用

把 [project/AGENTS-snippet.md](../skills/knowledge-capture/assets/project/AGENTS-snippet.md) 合并到该项目的 `AGENTS.md`。

不要覆盖已有规则。发生冲突时，以用户目标、安全边界和项目原有高优先级约束为准。

## 七、初始化项目知识层

在项目根目录发出：

```text
$knowledge-capture 初始化当前项目知识
```

技能会先检查已有文件，再按需创建：

```text
.cairn/config.yaml
cairn/LOG.md
cairn/ROADMAP.md
```

稳定主题出现后才创建 `cairn/<topic>.md`；真正采用外部知识后才创建 `cairn/Cited.md`。不会预建大量空文件。

初始化后，一个实质性任务的闭环是：

1. 任务前搜索相关 `cairn/*.md`；
2. 实现和验证时收集候选发现；
3. 主 Agent核实自身和子 Agent 输出；
4. 更新主题当前真相和 LOG；
5. 判断是否有长期知识候选；
6. 按 `writeMode` 展示候选、自动写入或禁止写入。

## 八、沉淀一次 Agent 任务

### 人工审核方式

```text
$knowledge-capture 复盘本次任务，先列出候选知识、证据、目标分类和待确认项，不要立即写入。
```

理想候选应包含：

- 建议标题；
- `origin_type` 和 `source`；
- 目标目录；
- 使用的正文模板；
- 核心结论；
- 来源路径或测试证据；
- 有效性、保密级别；
- 待验证项；
- 与现有笔记是否重复。

确认后再说：

```text
确认写入第 1、3 个候选；第 2 个暂不写。
```

### 审查子 Agent 发现问题

当任务末审查发现问题时：

1. 主 Agent不能直接把审查意见当事实；
2. 必须回到代码、测试、配置或运行结果核实；
3. 成立且有复用或防复发价值时自动调用本技能复盘；
4. 项目启用了 `cairn/` 时可更新项目层；
5. `explicit_only` 下只展示 Obsidian 候选，仍等你确认。

如果问题未成立、只是重复内容或没有长期价值，不生成空笔记。

## 九、导入 PDF、Word、PPT 和表格

### 先选择目标：提炼还是转换

提炼知识：

```text
$knowledge-capture 读取这些文件，按主题提炼知识候选。区分文档主张、已验证事实和待确认项。
```

近原文转换：

```text
$knowledge-capture 把这份使用手册直接转换为 Markdown，保留章节、正文顺序、表格和图位说明，并列出脱敏与缺失边界。
```

两者区别：

| 目标 | `capture_mode` | 结果 |
|---|---|---|
| 提炼可复用知识 | `knowledge_digest` | 按主题压缩、重组，突出结论和证据 |
| 尽量保留原资料 | `source_conversion` | 保留章节和正文顺序，只做必要清理、脱敏和导航 |

### PDF 的读取要求

- 先提取文本；
- 表格、图示、布局影响理解时渲染相关页；
- 扫描件使用 OCR；
- 无法识别的页明确列出，不根据模糊内容猜测；
- 记录页码、章节或图表编号作为证据定位。

### Office 文件的读取要求

- Word：保留标题层级、表格、批注或修订边界；
- PPT：保留幻灯片编号、标题、图表和演示者主张；
- 表格：保留工作表、列含义、单位、公式或口径；
- 大型二进制、数据库备份和构建产物不直接进入知识库。

### 多文件批量整理

先让技能做清单，不要让每个文件机械生成一篇笔记：

```text
$knowledge-capture 扫描这个资料目录，先给我文件清单、建议模板、建议分类、重复项和不应沉淀的文件，不要写入。
```

确认范围后再提炼或转换。相同主题的多份资料可以合并，互不相关的主题拆分。

## 十、整理教材、课程和书籍

学习目的优先使用 `learning-concept.md`：

```text
$knowledge-capture 把这门课程整理成可学习的知识笔记，按核心概念拆分，加入心智模型、易错点、自测问题和实践任务。
```

注意：

- 不按每章机械生成摘要；
- 按稳定知识主题拆分；
- 区分作者观点、事实和你的理解；
- 保留版本、章节和页码；
- 需要忠实概览整本资料时改用 `source-digest.md`；
- 需要完整转写时改用 `source-conversion.md`。

## 十一、处理自己的 Markdown 笔记

如果原笔记已经结构清晰：

```text
$knowledge-capture 把这些 Markdown 加入知识库，保留我的原有结构，只补必要 YAML、摘要、来源和待验证边界。
```

技能不应为了“看起来统一”强行套满模板。只有碎片、草稿、聊天流水或临时清单才需要先提炼重组。

## 十二、同步全局规则文件

### 步骤 1：配置镜像路径

```json
{
  "rulesMirrorPath": "08_AI_Workflows_AI与工作流/全局 AGENTS.md"
}
```

### 步骤 2：首次同步

```powershell
& '<SKILL_DIR>\scripts\sync-rules-mirror.ps1' `
  -SourcePath '<GLOBAL_RULES_FILE>' `
  -Profile default
```

输出状态：

- `created`：首次创建镜像；
- `updated`：内容变化后更新；
- `unchanged`：SHA-256 相同，无需写盘。

### 步骤 3：注册计划任务

```powershell
& '<SKILL_DIR>\scripts\register-rules-sync.ps1' `
  -SourcePath '<GLOBAL_RULES_FILE>' `
  -TaskName 'KnowledgeCapture-SyncRules' `
  -IntervalMinutes 1
```

推荐同时在全局规则中写明：任何 Agent 修改源规则后立即运行同步脚本；计划任务只是人工修改或异常中断时的兜底。

### 规则镜像边界

- 源规则是唯一真相；
- Vault 镜像只读，不在 Obsidian 内手工修改；
- 脚本只覆盖 profile 明确配置的受管镜像；
- 移动盘离线时不会回滚源文件，下一次计划任务继续尝试；
- `.obsidian` 不会被编辑。

## 十三、迁移 Vault 或资料路径

迁移前：

1. 检查目标目录是否为空或是否已有 Vault；
2. 备份源 Vault；
3. 记录源文件数量和 SHA-256；
4. 确认目标磁盘容量和文件系统；
5. 不删除旧 Vault。

迁移后：

1. 比对相对路径、文件数和 SHA-256；
2. 更新 `vaultPath`、`sourceRoots`；
3. 定向替换笔记中的旧来源根路径；
4. 运行 `resolve-vault.ps1`；
5. 检查 wikilink、YAML、分类和交接标签；
6. 确认新库稳定后，再单独决定是否删除旧库。

不要手工改 `.obsidian` 来修复历史工作区状态；让 Obsidian 在新位置打开后自行更新工作区缓存。

## 十四、常用请求示例

```text
$knowledge-capture 审计当前项目知识，找出与代码或测试不一致的旧结论。
```

```text
$knowledge-capture 把本次已验证的根因和防复发约束写入项目 cairn；Obsidian 只列候选。
```

```text
$knowledge-capture 把交接目录里的文档分类，所有生成笔记加“交接”标签。
```

```text
$knowledge-capture 这份 PDF 是 API 规格书，提炼契约、字段、错误语义、版本边界和待核实差异。
```

```text
$knowledge-capture 这批是我的个人笔记，保留原结构，不要把它们标成 Agent 运行经验。
```

## 十五、常见问题

### 配置文件找不到

检查：

```powershell
$env:KNOWLEDGE_CAPTURE_CONFIG
$env:KNOWLEDGE_CAPTURE_HOME
Test-Path "$env:USERPROFILE\.knowledge-capture\knowledge-capture.json"
```

### 提示不是 Obsidian Vault

确认 `vaultPath` 指向根目录，且存在：

```text
<vaultPath>/.obsidian/
```

### 中文脚本乱码

仓库 PowerShell 脚本使用带 BOM 的 UTF-8。若编辑器去掉 BOM，Windows PowerShell 5.1 可能误按系统编码读取；恢复 UTF-8 BOM 或使用 PowerShell 7。

### 为什么没有生成笔记

常见原因：

- 没有明确写入授权；
- 内容未验证；
- 与现有笔记重复；
- 只对当前聊天有用；
- 包含无法安全保留的秘密值；
- 无法可靠分类或来源不可追溯。

### 为什么 PDF 没有按 PDF 模板

模板按知识用途选择，不按文件格式选择。PDF 可以是故障案例、接口契约、学习资料、业务规则或原文转换。

### 为什么 Vault 里没有空白模板

模板是技能生成笔记时使用的内部资产。用户直接编辑 Vault 模板通常没有必要，且容易与技能版本不一致；需要查看模板时阅读仓库的 `assets/note-templates/` 和 [模板说明](templates.md)。

## 十六、完成验收清单

- [ ] 配置能被 `resolve-vault.ps1` 正确解析。
- [ ] Vault 存在 `.obsidian`，但技能未修改它。
- [ ] 默认写入模式为 `explicit_only`。
- [ ] 用户文档与 Agent 运行经验的 `origin_type` 正确。
- [ ] `source` 能识别具体资料或具体 Agent。
- [ ] 笔记进入正确用途目录。
- [ ] 交接来源包含 `交接` 标签。
- [ ] 文件名稳定且不带日期前缀。
- [ ] YAML、UTF-8、wikilink 和敏感信息检查通过。
- [ ] 规则镜像与源文件 SHA-256 一致。
- [ ] 没有重复、空白或仅记录聊天过程的笔记。
