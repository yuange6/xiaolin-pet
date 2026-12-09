# 小凛 V5 开发预览 · 5.0.0-dev.1

这是开发预览，尚未达到 V5.0 正式验收标准，也未公开发布。先使用包内 `启动V5隔离测试.cmd`，它将存档放在 `%LOCALAPPDATA%\XiaolinPetPreview\UserData` 下，不修改原桌宠存档；DeepSeek 仍使用当前用户已配置的密钥。

新增：本地生命状态与效用决策、能量收支和渐变体型、饮水/工作/摸鱼、桌边聊天气泡、人格文件、明确事实记忆及管理、真实活动日记、桌面玩具/生活道具、四个轻量小游戏。完整范围、限制和测试证据见 `docs/V5-开发验收.md`。

右键打开聊天、食物、玩具和生活道具。桌宠有焦点时按 Enter 打开聊天。输入 `记住：我喜欢蓝色` 可以保存长期记忆；敏感记忆仅本地查看。人格文本可在安装目录 `personality` 中编辑，重新对话即可加载。

本地隔离安装与覆盖验证可使用：`powershell -File install.ps1 -LocalZip <zip路径> -InstallDir <测试目录> -NoShortcuts -NoLaunch`。不要把开发包上传为稳定版 latest。

---

# 小凛的日常 · Windows 桌宠

Godot 4.7.2 项目。解压后用 Godot 打开 `project.godot`，或运行已导出的 Windows EXE。角色右键可打开陪伴、衣橱、回忆、聊天与工作及设置；关闭主窗口会回到桌宠。

## 一键安装与更新（推荐）

在 Windows 上打开 PowerShell，粘贴下面这一条命令并回车即可。它会自动下载最新版、安装到 `%LOCALAPPDATA%\XiaolinPet`、在桌面和开始菜单创建「小凛的日常」快捷方式，然后启动。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex (irm https://raw.githubusercontent.com/yuange6/xiaolin-pet/main/install.ps1)"
```

- **更新**：以后再次运行同一条命令即可。脚本会自动检测 GitHub 上的最新版本，关掉正在运行的旧程序后覆盖安装。你的 DeepSeek Key 和游戏存档会保留，不会丢失。
- **开机自启**：把命令末尾改成 `...install.ps1)) -Startup`（需按下方"带参数运行"的方式调用）。
- **不自动启动**：只想安装不启动，可在脚本参数里加 `-NoLaunch`。

带参数运行的写法（`-Startup` 开机自启，`-NoLaunch` 只安装不启动，可同时用）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "$c=(irm https://raw.githubusercontent.com/yuange6/xiaolin-pet/main/install.ps1).TrimStart([char]0xFEFF); & ([scriptblock]::Create($c)) -Startup"
```

国内网络若访问 raw.githubusercontent.com 慢，可把链接换成 `https://cdn.jsdelivr.net/gh/yuange6/xiaolin-pet@main/install.ps1`。也可直接到 Releases 页面手动下载 `XiaolinPet-4.2-Windows.zip` 解压后双击 `启动小凛.cmd`。

## 桌宠功能

- 10 套服装、24 件饰品；桌面巡游、拖动、摸头、喂点心、休息、整理毛发等互动。
- 每套服装含 8 帧基础姿势、8 帧扩展情绪与动作，并各有吃饱和偏瘦两版基础姿势。扩展帧包括不开心、生气、摸头、吃东西、伸懒腰、整理头发、竖耳倾听和甩尾。体型变化由逐步变化的饱腹状态驱动。
- 配饰按正面、跑动、坐下、睡觉分别定位。角色换装和设置沿用原有存档位置。
- 将一个普通文件拖到桌面小凛身上，会先显示文件名和大小。只有点击“移到回收站并喂食”后，文件才通过 Windows 回收站删除接口移动。默认仅接受当前用户桌面、下载、文档目录内不超过 50 MB 的普通文件；不接收文件夹、批量文件或系统目录文件。取消或移动失败不会增加饱腹度。该功能目前仅支持 Windows。

## 聊天与工作

简单问候、感谢、身份和功能说明可离线回应，不需要安装本地模型。其他聊天、计划、分析和写作草稿通过 DeepSeek API。最近 12 条对话保留在内存中；明确要求记住的信息及本地活动日记保存在本机存档中，按相关性检索少量条目。工作按钮只填入提示文字，不执行文件或网络操作。

启动高级聊天：

1. Windows 发布包中先运行 `配置DeepSeek.cmd`，输入自己的 API Key；密钥由 Windows 当前用户加密保存在本机，不进入 GitHub 或程序包。
2. 运行 `启动小凛.cmd`，它会启动桌宠与本机聊天桥接。其他电脑不需安装 Ollama 或 Python。
3. 右键桌宠选择“聊天与工作”。没有配置密钥时，离线基础对话仍可使用。

从源码运行时，可设置环境变量 `DEEPSEEK_API_KEY` 并运行 `python bridge/chat_bridge.py`，或运行 `python bridge/chat_bridge.py --setup` 加密保存密钥。桥接只监听 `127.0.0.1:8766`，使用 Python 标准库。

公开分发时每位用户应使用自己的 API Key。若未来提供共用额度，需另建带身份验证和额度控制的服务端代理；不能把共用密钥放在客户端。Windows 发布包内含独立的桥接 EXE；源码运行仍可使用 Python。

## 开发与测试

- 运行测试：`godot --headless --path . res://tests/pure_tests.tscn`
- 视觉检查：`godot --rendering-method gl_compatibility --path . res://tests/visual_capture.tscn`；在参数后添加 `-- --weight` 可检查体型图。
- 导出：`godot --headless --path . --export-release "Windows Desktop"`（需在 Godot 编辑器安装对应官方导出模板；仓库不包含模板二进制）。
- 存档：`%APPDATA%\Godot\app_userdata\小凛物语 · 霜星之约\`；保存版本仍为 5，旧版游戏进度仅归档到 `legacy` 字段。

公开仓库只包含源码和必要素材，不包含 API Key、用户存档或私人聊天。角色素材由项目提供者确认可以公开；第三方进一步使用这些素材的授权范围尚未单独声明。
