<h1 align="center">Anima</h1>
<p align="center">
  <strong>住在 Mac 桌面上的小龙，替你留意 Codex 什么时候需要你。</strong>
</p>
<p align="center">
  <a href="README.md">English</a> ·
  <a href="#快速安装">快速安装</a> ·
  <a href="#跟随-codex">跟随 Codex</a> ·
  <a href="#隐私">隐私</a> ·
  <a href="AGENTS.md">Agent 指南</a>
</p>

<p align="center">
  <img src="docs/flight.webp" width="760" alt="Astra 振翅起飞，在半空转身，轻轻落回原处">
  <br>
  <sub>飞一个来回 · 297 帧 · 11.88 秒</sub>
</p>

**她叫 Astra。** 你切到别的窗口后，Codex 还在跑工具，她就在屏幕一角翻书施法。要是她突然抱起胳膊，用尾巴敲地板，右键点「打开关联会话」，就能回去看看哪个任务在等你。

做 Anima 的起因很简单。我们想让她**飞到一半就能掉头**。Codex V2 原生宠物的每个标准动作只有 4–8 帧，光是振一次翅膀就快用完了。于是我们给她做了一个独立的透明窗口，以 **25 帧/秒**播放动画。起飞、收腿、转身、落地，每个动作都能按自己的节奏来，也不用修改 Codex 客户端。

## 快速安装

**Apple 芯片 Mac · macOS 14 或更高版本 · Xcode 命令行工具**

```sh
git clone --depth 1 https://github.com/jiaxing-guo/Anima.git
cd Anima
./install.sh
```

如果还没有 Git 或 Swift，先运行 `xcode-select --install`，按提示完成安装。也可以[直接下载 ZIP](https://github.com/jiaxing-guo/Anima/archive/refs/heads/main.zip)，解压后在项目目录打开终端，只运行 `./install.sh`。

脚本会在本机编译、签名并启动 `~/Applications/Anima.app`。看一眼屏幕右下角，再找找**菜单栏里的月亮**。应用不占程序坞，不添加登录项，也不需要 API 密钥或管理员密码。没装 Codex 也可以养。

**先试两个动作** · 双击让她跳一下，再右键选「播放动作 → 飞一圈」。

## 和 Astra 过一天

| Codex 在跑工具 | 任务出错了 | 安静了两分钟 |
|:---:|:---:|:---:|
| ![Astra 在摊开的书上画出魔法阵](docs/spell.webp) | ![自己的小云朵一道闪电劈中了龙角](docs/error.webp) | ![Astra 枕着尾巴睡着，醒来揉揉眼睛](docs/sleep.webp) |
| 符文亮起，书又翻了一页。 | 清清嗓子，假装什么都没发生。 | 尾巴归她枕，龙角间留给小云朵。 |

为了看清白色的头发和翅膀，预览加了深色底。桌面上只有她和小云朵，背景透明。

| 你可以这样做 | 她会怎么回应 |
|---|---|
| 单击、双击、拖动 | 挥手、跳跃、记住你给她挑的位置。 |
| 待机时在她身边移动鼠标 | 她会跟着指针转头，有 16 个注视方向。把鼠标停在额头上，她会闭眼让你摸摸。 |
| 右键点她，或点菜单栏月亮 | 随时播放 10 组动作，调整大小、隐藏或重置位置。 |
| 关掉「空闲时飞一圈」 | 她不会再自己飞走。想看飞行时，仍可从菜单手动播放。 |

## 跟随 Codex

「跟随 Codex」默认开启。装好就能通过本地会话事件联动，Hooks 可以以后再配。

- **思考和工作** · 她会托腮、翻书或检查卷轴。碰上长任务，偶尔还会换个动作。
- **等你回复** · 多个任务同时运行时，等你输入的会话优先。菜单里出现「打开关联会话」时，点一下就能跳过去，即使它不在当前窗口。
- **完成任务** · 正常结束时她可能跳起来庆祝。中断不算完成，两次庆祝至少间隔 18 秒。

> [!TIP]
> 她在读卷轴，Codex 就一定在审查代码吗？长任务里她也会自己翻翻卷轴。菜单第一行是正在播放的动画，第二行才是 Anima 收到的任务信号。

<details>
<summary><strong>可选 · 让 Codex 通过 Hooks 直接通知她</strong></summary>

安装 Anima 后，在仓库根目录运行下面的命令。

```sh
swift scripts/hooks.swift install
```

1. 在 Codex CLI 里输入 `/hooks`，检查指向 `$HOME/Applications/Anima.app/Contents/MacOS/AnimaEvent` 的六条命令，认可后再信任。
2. 开一个新任务，点菜单栏月亮，查看「最近 Hook」的时间。
3. 如果没有时间记录，检查「跟随 Codex」是否开启，以及六项 Hooks 是否均已启用并受信任。

[配置脚本](scripts/hooks.swift) 会先备份已有的 `$CODEX_HOME/hooks.json`，默认路径是 `~/.codex/hooks.json`，并保留其他条目。六种事件包括提交提示、工具开始与结束、请求审批、任务结束和中断。详见 [Codex Hooks 文档](https://developers.openai.com/codex/hooks/)。

</details>

## 隐私

Anima 在本机运行，保存偏好设置和窗口位置，不调用模型，也不上传对话。要停止读取本地会话和接收事件，请**关闭「跟随 Codex」**。只隐藏窗口会继续联动。

<details>
<summary>具体会读取哪些数据？</summary>

- [会话读取器](Sources/Activity.swift) 以只读方式打开 `~/.codex/state_5.sqlite`，查看最近 15 分钟更新的最多 12 个未归档会话。从 `~/.codex/sessions` 下有变化的日志中，每个文件最多读取末尾 256 KiB，提取事件类型、工具名称和消息阶段，不保存对话。
- [文件变化通知](Sources/Watch.swift) 触发更新，每 15 秒再补查一次。短暂事件、自定义存储路径或 Codex 本地格式变化都可能影响识别。
- 可选的[本地助手](Sources/Helper.swift) 接收 Codex 提供的事件 JSON，只把会话 UUID、事件名和动作传给 Anima，无法替你批准工具请求。要让 Codex 停止调用助手，请移除 Hooks。

</details>

## 更新与卸载

**更新** · 先从月亮菜单退出 Anima。用 Git 安装的，在仓库根目录依次运行 `git pull --ff-only` 和 `./install.sh`。用 ZIP 安装的，下载新版并解压，再运行安装脚本。

**卸载** · 如果启用过 Hooks，先在仓库根目录运行下面的命令。

```sh
swift scripts/hooks.swift remove
```

然后从菜单栏退出 Anima，把 `~/Applications/Anima.app` 移到废纸篓。

## 构建与贡献

Anima 用 Swift 和 AppKit 开发。[渲染器](Sources/Desktop.swift) 播放 10 组共 **1,680 帧透明 PNG**，其中包含姿势停留和局部运动。[动作调度器](Sources/Behavior.swift) 决定什么时候播放哪一组。

| 命令 | 结果 |
|---|---|
| `./build.sh` | 编译并在本机签名，生成 `build/Anima.app`，不安装。 |
| `./build.sh --test` | 在已登录的 Mac 图形桌面上测试事件、Hooks、动画和手势。 |

源码结构、素材规格和测试约定见 [AGENTS.md](AGENTS.md)。[反馈问题](https://github.com/jiaxing-guo/Anima/issues/new)时，请说明 macOS 版本、预期动作和实际表现。请勿附上私人会话日志。

## 许可与美术

本项目使用 [MIT + NO CLAUDE（MITNC-1.0）](LICENSE)，遵守条款即可商用。第 2 条排除 Anthropic 及其中定义的其他主体，同时保留独立用户为自身非 Anthropic 目的选择工具的自由。详见[上游许可原文](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)。

Anima 是独立项目，与 OpenAI 无隶属或背书关系。Astra 的美术基于角色参考图，使用 AI 辅助制作。第三方角色和商标权利归各自权利人。再次分发美术或用于品牌宣传前，请核对相关授权。
