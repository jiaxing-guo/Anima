# Anima

[English](README.md) · [安装](#安装) · [Agent 指南](AGENTS.md) · [MITNC-1.0](LICENSE)

**给 Codex 桌宠更多帧，也给动作留足时间。** Astra 会在工具运行时翻书施法，等你回复时用尾巴拍地，空闲时把尾巴抱过来当枕头。

![Astra 从提裙起飞到空中折返、落地](docs/flight.webp)

Codex V2 原生宠物图集的每个标准动作有 4–8 帧。Anima 读取本地活动，在独立的透明窗口里按 **25 帧每秒**播放各自长度的动画。上面这一趟飞行用了 **297 帧、11.88 秒**，从起飞、展翼、空中转身到落地都能看到。无需修改 Codex 客户端。

| 翻书施法 · 110 帧 | 报错炸毛 · 144 帧 | 抱尾入睡和醒来 · 260 帧 |
|:---:|:---:|:---:|
| ![魔法从书页升起](docs/spell.webp) | ![云朵吓了她一跳](docs/error.webp) | ![Astra 把尾巴当枕头](docs/sleep.webp) |

内置角色 Astra 有 **10 组动画、1,680 帧透明画面、16 个注视方向**。帧数包含姿势停留和局部运动。预览加了深色背景，桌面实际显示为透明。

## 安装

需要 **Apple 芯片 Mac、macOS 14 或更新版本**，以及 Xcode 命令行工具。如果尚未安装，先运行一次 `xcode-select --install`，完成系统安装提示。下载并解压仓库或用 Git 克隆，在仓库根目录运行

```sh
./install.sh
```

脚本会编译、在本机签名、安装到 `~/Applications/Anima.app` 并启动。无需管理员权限、API 密钥、包管理器或后台服务。Astra 会出现在屏幕右下方，菜单栏会出现月亮图标。应用没有程序坞图标，也不会设置开机自启。未安装 Codex 时仍能作为普通桌宠运行。

更新前先退出 Anima，再运行安装脚本。只编译用 `./build.sh`。在已登录的图形桌面运行 `./build.sh --test` 可执行完整测试。

## 互动

| 操作 | 反应 |
|---|---|
| 单击、双击、拖动 | 挥手、跳跃、移动位置 |
| 在桌宠窗口内移动鼠标、悬停在额头上 | 视线跟随、闭眼享受摸头 |
| 右键角色或点击菜单栏月亮 | 播放任意动作、调整大小、隐藏、重置位置、退出 |
| 打开关联会话 | 有对应任务时，跳转至 Codex 会话 |

空闲时会轮换挥手、托腮和飞行，两分钟后可以抱尾入睡。长任务中会穿插其他动作。菜单第一行显示正在播放的动画，第二行显示实际任务信号。看到她偶尔检查卷轴，不代表 Codex 正在审查代码。自主动作、飞行、鼠标互动和睡眠可以分别关闭。

## Codex 联动

默认开启「跟随 Codex」。Anima 监听本机会话写入，从事件判断思考、工作、审查、等待、报错和结束。正常完成时可以跳跃庆祝，中断不会触发庆祝。多会话时优先显示等待回复的任务，可能与前台窗口不同。

**可选 Hooks** 能直接接收提交提示、工具开始和结束、请求审批、任务结束及中断信号。装好应用后，在仓库根目录运行

```sh
swift scripts/hooks.swift install
```

进入 Codex CLI，输入 `/hooks`，检查指向 `$HOME/Applications/Anima.app/Contents/MacOS/AnimaEvent` 的六个命令，确认后自行信任。启动新任务，在 Anima 菜单查看「最近 Hook」。脚本会保留其他条目，并在修改已有文件前备份。[Codex Hooks 官方说明](https://developers.openai.com/codex/hooks/)

### 本地数据与限制

- 应用通过 macOS 文件通知监听变化，每 15 秒补查一次。只读访问 `~/.codex/state_5.sqlite` 和 `~/.codex/sessions` 下最近 15 分钟更新的最多 12 个未归档会话，读取有变化文件末尾最多 256 KiB。自定义目录或存储格式变化可能影响联动，短暂或未记录的事件也可能漏掉。
- 应用保存偏好设置和窗口位置，不保存对话、不上传事件、不调用模型。可选助手接收 Codex 提供的 JSON，只向桌宠传递会话 UUID、事件名和动作，不执行任务或批准请求。
- 取消勾选「跟随 Codex」会停止监听和本地读取。隐藏只收起窗口。要停止 Codex 调用助手，请按下文移除 Hooks。

## 卸载

如果启用了 Hooks，在删除应用前先从仓库根目录运行下方命令，移除 `$CODEX_HOME/hooks.json` 中的 Anima 条目。默认文件为 `~/.codex/hooks.json`。

```sh
swift scripts/hooks.swift remove
```

从菜单栏退出 Anima，将 `~/Applications/Anima.app` 移到废纸篓。

## 许可与美术

本项目采用 [MIT + NO CLAUDE（MITNC-1.0）](LICENSE)。遵守许可条款即可商用。第 2 条排除 Anthropic 及该条定义的其他主体，并保留独立用户为自身非 Anthropic 目的选择工具的自由。详见[上游 1.0 原文](https://github.com/the-shop/mitnc/blob/v1.1/versions/MITNC-1.0/LICENSE)。

Anima 是独立项目，与 OpenAI 无隶属或背书关系。Astra 的美术基于角色参考图，使用 AI 辅助制作。许可不授予第三方角色或商标权利。再次分发美术或用于品牌宣传前，请核对相关授权。
