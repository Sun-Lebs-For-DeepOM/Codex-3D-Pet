# 角色包开发指南

每次构建会把一个角色和渲染器静态打包。普通用户只需要 EXE。开发者可以从 examples/sprout 复制一份模板，给新角色设置独立的 ID 和显示名，无需修改窗口联动和安装程序。

## 从模板开始

安装 Python 3 和 Pillow 后，在仓库根目录执行以下命令。模型与图集重建会改写所选包内的派生文件，请使用自己的工作副本。

~~~powershell
Copy-Item -Recurse examples/sprout out-demo
# 编辑 out-demo/pet.json，改成唯一的 id 和 displayName
# 修改 out-demo/model.py 中的颜色、形状或关节部件
python out-demo/model.py
./build.ps1 -Pack ./out-demo -RenderSheet -Test
~~~

检查 out/<id>/proof.png 的动作和边缘，再运行同目录的安装器。修改显示名或 ID 后需要重新编译。不同角色要使用不同的显示名，辅助程序通过名称匹配桌宠。

| 文件 | 用途 |
| --- | --- |
| pet.json | Codex sprite v2 清单。id 以小写英文字母开头，共 2 至 48 位，可含数字和短横线。displayName 为 1 至 24 个字母、汉字、数字或 ·、_、-。spritesheetPath 为本目录的 WebP 文件名 |
| pet.bin | 模型、绑定和一张 PNG 贴图。生成方式见 [model.py](../examples/sprout/model.py) |
| face.ico | 应用和托盘图标 |
| 清单指定的 WebP | 1536 × 2288，8 列 11 行，每格 192 × 208。可用 -RenderSheet 重新导出它和图标 |
| NOTICE.md | 可选，随程序安装的角色权利说明 |
| pet.hlsl | 可选，替换默认着色器。沿用 vsMain 和 psMain 入口、顶点布局和 Pose 常量缓冲 |
| identity.json | 旧项目迁移可选。提供 folder、window、mutex 和三段数字 version，用于沿用原安装目录、窗口类与单实例锁。新角色省略此文件 |

## 网格接口

数据按小端存放。前 32 字节是 8 个 uint32，依次表示 PNG 字节数、顶点数、索引数和五个批次各自的索引数。随后依次存放 PNG、顶点数组和 uint16 三角形索引数组。整包不超过 4,000,000 字节，最多 65,535 个顶点。五批按身体、待机手臂、工作手臂、终端、提示特效排列。

每个顶点占 28 字节。坐标 Y 向上、Z 朝观众，脚底约为 y=0，头部中心约为 y=4。姿态参数见 [gfx.hpp](../src/gfx.hpp)，关节轴心和材质见 [pet.hlsl](../src/pet.hlsl)。

| 字节偏移 | 数据 |
| --- | --- |
| 0 | 3 个 float32 位置 |
| 12 | 4 个有符号 8 位归一化法线分量，末位填 0 |
| 16 | RGBA 各 1 字节 |
| 20 | UV 各 1 个 uint16，归一化 |
| 24 | 4 个 uint8，部件编号、关节权重、种子、强调系数 |

默认双足绑定使用 0、1 控制身体和衣装，2 为头部，3 为贴图脸，4、5、6 为发束、头饰和镜片，7 至 10 为两组左右臂，11 至 13 为终端特效，14 至 16 为头发细节，17、18 为双腿，19 为提示特效。头部种子 251 启用 LED 眨眼，手臂种子 252 为宽头盔留出挥手空间。差异很大的角色可以提供自己的着色器实现不同的绑定。

## 验证

-Test -Headless 检查任务去重、并发、20 秒提醒、安装、启动项和卸载。-Test 额外创建独立测试窗口，验证 Direct3D 渲染、交互与恢复。-RenderSheet 需要 Direct3D 11 和 Pillow，生成 73 帧有效画面，检查边缘、行内重复和无损往返。仅构建自己信任的角色包，特别是自定义着色器和模型脚本。
