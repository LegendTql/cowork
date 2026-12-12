# cowork

[English](README.md) · **中文**

让多人和多个 coding agent 在同一个仓库里**同时**工作，并共享同一份上下文。

## 为什么

如今 coding agent 的能力已经足够，真正缺的往往是上下文。每开一个新 session、每来一个新协作者、
每次在 Claude Code、Codex、Cursor、Gemini 之间切换，都要从零开始：
*这个项目是什么？进展到哪了？谁在做什么？当初为什么这么设计？*

cowork 把这些上下文**放在仓库里**，变成几个所有 agent 都会读写的普通文件：

- **人与人共享上下文。** 新加入或离开一周后回来的协作者，读一下 `STATUS.md` 和最近的日志就能接上，不用再开会同步。
- **agent 与 agent 共享上下文。** 不管下一个 session 用的是哪个 agent，都能从上一个 agent 学到的东西继续，因为规则和历史都在文件里，而不在某个工具的记忆里。
- **多人并行工作。** 每个人认领一个工作流（workstream）；日志一次 session 一个文件；两个人认领同一件事时，git 本身就会拦住。

不需要服务器、机器人或任务队列。只有文件和 git。

## 快速开始

在任意 git 仓库（新的或已有的）根目录执行：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/main/init.sh)
```

它会列出创建了哪些文件，并打印只针对这些文件的 `git add -- … && git commit …` 命令（工作区里的其他改动不会被提交）。运行它，然后 push。

想先看看脚本内容？克隆到本地再运行，效果相同：

```bash
git clone https://github.com/LegendTql/cowork ~/cowork
cd your-project && bash ~/cowork/init.sh
```

协作者什么都不用装，照常 `git clone` 项目即可，文件已经在仓库里了。

`init.sh` 从不覆盖已有文件。如果你已经有 `AGENTS.md` 或 `CLAUDE.md`，它只会在末尾追加内容。

## 会安装什么

```
your-project/
├── AGENTS.md    所有 agent 遵守的规则（cowork 标记之间）+ 你自己的项目说明
├── CLAUDE.md    指向 "@AGENTS.md"（Claude Code）
├── GEMINI.md    指向 "@AGENTS.md"（Gemini CLI）
├── STATUS.md    实时看板：每个工作流一节
├── log/         每次 session 一个文件：log/2026-12-12-alice-auth.md
└── doc/         长期知识
    ├── README.md      索引
    ├── overview.md    项目是什么、现在怎么搭的
    ├── decisions/     每个决策一个文件
    ├── sop/           可重复的操作流程
    └── roadmap/       未来的想法——是想法池，不是任务队列
```

有人在工作时，`STATUS.md` 大概是这样：

```markdown
## auth
owner: Alice · Claude Code · since 2026-12-12
state: token refresh done; logout pending
next: connect logout to the new session store
blocked: none
last log: log/2026-12-12-alice-auth.md
```

## 日常流程

用平常的话跟 agent 说就行，`AGENTS.md` 里的规则会告诉它该做什么。

| 你说 | agent 会做 |
|---|---|
| "start session on auth"（开始 auth 的 session） | `git pull`，读 `STATUS.md` 和 auth 最近的日志；不知道你是谁时会问你名字；在 `STATUS.md` 里**认领**这个工作流并立即 push；创建本次 session 的日志 |
| "record this in the log"（记到日志里） | 立刻把发现写进本次日志，而不是等到最后 |
| "end session"（结束 session） | 写完日志（完成了什么 / 决策 / 未解决问题 / 下一步），更新或释放自己在 `STATUS.md` 的那一节，`git pull --rebase`，commit，push |

**认领。** 认领就是在工作流的 `owner:` 行写上自己的名字并马上 push。如果两个人同时认领同一个工作流，
git 会拒绝第二个 push；那个 agent 会 pull、看到已被认领，然后问它的人类该怎么办。git 就是锁。

**过期的认领。** 如果一个工作流超过 `stale-after`（默认 `7d`，写在 `STATUS.md` 开头）没有新日志，
别人可以接手——接手的人要在自己的日志里写明
`took over "billing" from Bob; last activity 2026-12-01`。不会删除任何东西。

**两个人同时工作：**

```
Alice + Claude Code ── 认领 "auth" ──── 工作 ── 写日志 ── 释放 ──┐
Bob   + Codex       ── 认领 "billing" ── 工作 ── 写日志 ─────────┴──▶ 双方都能顺利 push
```

日志文件不会冲突（一次 session 一个），决策不会冲突（每个一个文件），每个人只改自己在 `STATUS.md`
里的那一节，所以 git 能自动合并。测试用例证明了这一点。

## 支持的 agent

任何会读 `AGENTS.md` 或支持 `@AGENTS.md` 导入的工具：Claude Code、Codex、Cursor、GitHub Copilot、
Gemini CLI 等。规则只放在一个地方：`AGENTS.md`。

## 更新

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/main/update.sh)
```

只替换 `AGENTS.md` 中 `cowork:begin` / `cowork:end` 标记之间的内容。你的项目说明、日志、状态和文档都不会被改动。
commit 并 push 之后，其他人下次 pull 就能拿到。

固定到某个版本而不是 `main`：

```bash
COWORK_REF=v0.1.0 bash <(curl -fsSL https://raw.githubusercontent.com/LegendTql/cowork/v0.1.0/init.sh)
```

## 常见问题

**我已经有 `AGENTS.md` 了。** `init.sh` 会追加 cowork 规则块，保留你写的全部内容。你自己的说明可以放在标记的上方或下方。

**我的 `.gitignore` 忽略了 `log/`**（Rails 默认如此）。`init.sh` 会发现这一点，不做任何改动，并打印需要加到 `.gitignore` 的具体几行。被 git 忽略的日志永远不会被共享。

**我已经有 `docs/` 目录。** 保留即可。`docs/` 通常是面向用户的公开文档；`doc/` 是仓库里人和 agent 共享的工作知识。

**7 天可以改吗？** 可以——修改 `STATUS.md` 顶部的 `stale-after:`（例如节奏快的团队用 `2d`，兼职项目用 `30d`）。

**为什么不用服务器、队列或任务调度？** 每多一个组件，协作者就要多安装、多信任一样东西。文件加 git 已经提供了历史、合并和锁。

## 参与贡献

`bash tests/run.sh` 运行全部测试（如已安装 `shellcheck` 也会一并检查）。
修改规则时编辑 `kit/AGENTS.block.md` 并提升 `kit/VERSION`，有测试检查两者一致。
本仓库自己也在使用这套协议——见 `AGENTS.md`、`STATUS.md` 和 `log/`。

## 致谢

cowork 的灵感来自 [meta-agent](https://github.com/ErvinXie/meta-agent)：它展示了 git 仓库可以作为 agent 的记忆，
任何 coding agent 都可以作为运行时。meta-agent 侧重于一个人把工作交接给下一个 session；cowork 补上了并行协作需要的部分：
与具体 agent 无关的 `AGENTS.md`、实时的 `STATUS.md`、由 git 保证的认领机制，以及能干净合并的文件布局。

## 许可证

[MIT](LICENSE)
