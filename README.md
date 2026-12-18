# Codex 3D Pet

为 Windows 版 Codex 制作实时 3D 桌宠。框架负责渲染、任务提醒、旋转、原生窗口交互和安装。每个角色包可以单独构建成一个安装器。

**[下载原创示例「芽芽·3D」](https://github.com/Sun-Lebs-For-DeepOM/Codex-3D-Pet/releases/latest/download/sprout-3d-Setup-x64.exe)**　·　[校验值和版本](https://github.com/Sun-Lebs-For-DeepOM/Codex-3D-Pet/releases)　·　[开发角色包](docs/packs.md)　·　[MIT](LICENSE)

![芽芽的待机、跑步、挥手、跳跃、跌坐、提醒、工作、庆祝与转头动作](docs/sprout.png)

## 试用芽芽

1. 准备 Windows x64、Direct3D 11 显卡、.NET Framework 4.x 和带自定义宠物功能的 Codex 桌面端。安装器未签名，请核对发布页的 SHA-256。
2. 运行安装器。它优先读取 CODEX_HOME，默认使用 %USERPROFILE%\.codex。自定义路径请选择 pets 的上级目录。按需勾选登录启动，点击「安装并启动」。
3. 在 Codex 的「设置 → 宠物」刷新，选中并显示「芽芽·3D」。移开鼠标，托盘应显示「实时渲染中」。发送一条任务试试。

想安装银狼？请直接前往[独立角色包](https://github.com/Sun-Lebs-For-DeepOM/SilverWolf-Codex-Pet)。每个安装器都包含运行时，用户无需单独安装框架。

| 操作 | 桌宠反应 |
| --- | --- |
| 开始任务 | 展开终端，交替打字 |
| 多任务完成 | 每个回合单独庆祝，继续处理剩余任务 |
| 任务失败 | 跌坐后站起，手动中断跳过失败动作 |
| 等待回复 | 保留感叹号，每 20 秒再挥一次手 |
| 靠近、拖动、点击 | 交还原生交互，移开鼠标后恢复实时画面 |
| 按住 Shift 再拖动 | 自由旋转，Shift 加中键回正 |
| 双击托盘图标 | 暂停或恢复实时模式 |

每个角色使用独立的辅助程序。切换角色后，未选中的程序会释放渲染资源，保留轻量的窗口检测。退出辅助程序后仍可使用原生动画。卸载时先切换宠物，从托盘退出，再运行同版安装器选择「卸载」。同名安装前已有的相同图集会保留。

## 构建自己的角色

需要 Windows x64、PowerShell 7、MinGW-w64 的 g++ 和 windres，以及系统 .NET Framework 4.x 编译器。示例自带模型和图集，可离线编译。

~~~powershell
# 默认构建芽芽并在独立窗口做渲染测试
./build.ps1 -Test

# 替换为其他本地角色包
./build.ps1 -Pack D:\Pets\my-robot -Test
~~~

输出位于 out 下与角色 ID 同名的目录。只分发其中的 *-Setup-x64.exe 即可。无显示环境使用 -Test -Headless。框架按角色编译，当前支持约定的网格、关节与着色器接口。任意 GLB、VRM 文件需要先转换。详见[角色包格式与重建步骤](docs/packs.md)。

## 工作方式与隐私

- 辅助程序通过 Windows 辅助功能识别桌宠名称和状态，临时裁剪原生角色区域，在同一位置叠加 Direct3D 画面。另一个同名进程负责异常退出后恢复。程序不修改 Codex 安装文件。
- 只在选中目标宠物时监听任务。在本机只读查询 thread_history_1.sqlite 和 state_5.sqlite，通过 SQLite 检查消息 JSON 中的提问、回复标记和编号。程序不保存问答正文，不上传任务内容，也不会替你审批。
- 芽芽的程序目录为 %LOCALAPPDATA%\Codex-3D-Pet-sprout-3d。runtime.txt 中 renderer=1 表示实时渲染已开启，db_ready=1 表示任务查询可用。codex-home.txt 保存本机路径。请勿公开上传个人配置和数据库。
- 依赖客户端窗口结构和本地数据格式。客户端更新、系统动画设置和界面语言可能影响识别，短暂审批可能漏报。以 Codex 本身提示为准。画面异常时退出辅助程序，再隐藏并显示宠物。

## 许可

本仓库的框架、构建工具和原创示例芽芽采用 [MIT 许可证](LICENSE)。其他仓库的角色素材遵循各自声明。本项目由社区独立开发，与 OpenAI 无官方关联。
