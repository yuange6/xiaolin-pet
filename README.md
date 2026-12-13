# 小凛物语 · V5.0

**[下载 Windows x64 版](https://github.com/yuange6/xiaolin-pet/releases/download/v5.0.1-rc.12/XiaolinPet-5.0.1-rc.12-Windows.zip)**　·　[5.0.1-rc.12 候选版说明与校验文件](https://github.com/yuange6/xiaolin-pet/releases/tag/v5.0.1-rc.12)

Windows AI 桌宠，基于 Godot 4.7.2。保留原有狐耳人物和十套服装，新增薄荷雏菊茶裙和两套隐藏款。打开衣箱点击「领取薄荷茶裙」即可穿上。饰品改为三种融入服装原画的造型细节。

## 启动与聊天

解压 Windows 包，双击 `启动小凛.cmd`。首次体验可运行 `启动V5隔离测试.cmd`，使用独立测试存档。未配置 DeepSeek 时，桌宠生活、互动、玩具、小游戏和基本问候仍可使用。

运行 `配置DeepSeek.cmd` 设置现有 DeepSeek API Key。密钥由 Windows 当前用户加密存放，本次未更换模型服务。右键选择“和小凛聊天”，或按全局快捷键 **Ctrl+Alt+L**，即可在小凛附近输入。支持连续对话、真正的流式回复、复制、暂停、取消、展开和关闭。聊天历史面板是可选入口。

所有活动围绕原桌宠展开：翻牌是身边的六张悬浮卡片，喂食、换装、运动等使用贴身小选择器，不打开独立的大界面，也不放置第二个角色。仅提供陪伴聊天，没有工作助手或任务面板。

## 生活与互动

- 本地需求决策管理饮食、饮水、体力、疲劳、清洁、情绪、压力、探索与社交。可选择自由、安静或睡眠模式。
- 八种食物使用不同能量和偏好；体型随长期能量收支平缓变化。腹部局部网格变形，不整体拉宽人物。
- 十种运动有准备、执行与恢复过程。疲劳、缺水或用户触摸、拖拽会中断运动。
- 头、耳、尾、下巴、肚子、脚有不同反应；长按抱抱，按住 Shift 拖动可梳毛。连续快速戳动可能短暂躲开，睡眠中触摸会迷糊回应。
- 八种玩具、十一种生活道具可召唤、移动或收起。小凛会追逐、带回玩具，也会使用床、书桌、水碗等道具。
- 保留两款动画交互小游戏：**霜星翻牌**和**冰晶接球**。接球需拖动小球实际抛出；每次接回后等待下一次抛球。
- 十一套常规服装、两套隐藏款和原角色都有十二种新增生活动作。春装冰晶发饰、冬装围巾、水手服胸针直接画入对应造型，不再叠加易穿模的浮动饰品。旧饰品存档记录保留在迁移数据中。

## 记忆、人格与备份

输入 `记住：我喜欢蓝色` 保存明确事实。冲突信息需由用户选择更新、保留或同时记录。回忆面板支持搜索、分类、编辑、固定、删除、查看来源和敏感标记；敏感条目不送给模型。

最近十二条对话和长期记忆保存在本机。每日总结、习惯和成长依据来自实际事件；没有运行的时间不会编造经历。人格与成长面板可以查看变化并整理已有记录。安装目录 `personality` 中的文本和 JSON 可编辑；重新加载配置或重启后生效，聊天不能覆盖核心文件。

设置中可导出完整 ZIP 备份，包含存档、每日活动日志及删除标记，附 SHA256 完整性校验。仍支持导入旧 JSON 存档。恢复旧备份也遵守当前删除标记，避免已经忘记的信息复活。API Key 独立保存，不包含在该 ZIP 中。

## 安装与更新

**在线安装**　下载仓库的 [install.ps1](https://raw.githubusercontent.com/yuange6/xiaolin-pet/main/install.ps1)，检查脚本后，在它所在的文件夹打开 PowerShell 并运行以下命令。安装前建议在设置中导出存档备份。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

**本地安装**　将脚本和 Windows ZIP 存放在同一文件夹，先用 `Get-FileHash` 与发布页的 `SHA256SUMS.txt` 核对安装包，再运行以下命令。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -LocalZip .\XiaolinPet-5.0.1-rc.12-Windows.zip
```

可附加 `-Startup` 创建开机快捷方式，或 `-NoLaunch` 只安装。隔离验证使用 `-InstallDir <测试目录> -NoShortcuts -NoLaunch`。

在线安装会自动下载最新发布的 Windows 包并校验 SHA256，查询失败时保留当前安装。版本清单防止自动降级。覆盖更新保留密钥、用户存档及已编辑的人格文件，并补充新增人格模块。

文件喂食会先显示确认框。仅接受当前用户桌面、下载或文档目录内不超过 50 MB 的普通文件；用户确认后移到 Windows 回收站。取消或失败不会给奖励，不接收系统文件、目录或批量文件。

## 源码与验证

用 Godot 4.7.2 打开 `project.godot`。桥接使用 Python 标准库；Windows 包自带独立桥接 EXE，无需用户安装 Python、Ollama 或额外数据库。

```powershell
$env:GODOT_BIN = '<Godot控制台EXE路径>'
python -m unittest discover -s tests -p test_chat_bridge.py
& $env:GODOT_BIN --headless --path . res://tests/pure_tests.tscn
```

其他测试场景在 `tests` 中。生成素材的透明清理工具只在开发机依赖 Pillow、NumPy 和 OpenCV。构建前提交代码，再运行 `packaging/build-v5.ps1 -GodotPath <Godot控制台EXE> -PythonPath <含PyInstaller的Python>`；源码 ZIP 来自同一 Git 提交。

完整操作说明、技术说明、验证记录和公开发布前确认事项见 `docs`。本机仅有一台显示器，实际多屏与其他机器 DPI 的验证范围须以验证记录为准。

## 本地复验

在 ZIP 所在目录保留同批次独立下载的 SHA256SUMS.txt，用 sha256sum -c SHA256SUMS.txt 校验两个压缩包。仅下载 Windows 包时可用 Get-FileHash 对照对应行。清单不在 ZIP 内。解压后运行 `.\XiaolinPet.exe --headless -- --verify-package`，rc.3 起也支持 `.\XiaolinPet.exe --headless --verify-package`。旧版必须使用分隔符。程序内检查仅验证资源，不能替代压缩包哈希核对。

人格记忆专项的使用方法、备份边界和资源实测见 [使用与复验](docs/人格记忆使用与复验.md)，源码调研与取舍见 [开源机制研究](docs/开源机制研究.md)。
