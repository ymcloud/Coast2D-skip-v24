# 迷你原 · expressions-v43 同引擎复刻交付

**接手任务**　请将目标平台已有工程更新到本次提交。目标使用相同引擎，编辑器不同。先备份并检查本地改动，保留平台自己的项目 ID、资源映射、账户、存档、服务端校验和已有适配。按本页还原到新目录，再将客户端、服务端、节点与资源配套合并。用目标工具自己的导入和运行接口，无需安装 MiniWorld Studio 或接入原机 MCP。完成后实际运行，按第 5 节逐项报告实测结果、未验证项与差异。

仓库名沿用 Coast2D-skip-v24。交付标记为 expressions-v43，脚本启动标记仍为 `stone-v42`，最后一次更新只涉及大招头像。相对 [map-v35](https://github.com/ymcloud/Coast2D-skip-v24/commit/918b8951e1eca45a5c962b6726d385e9144b6246) 的导入树新增 372 项、替换 35 项、删除 0 项。以 [05_Changes.tsv](05_Changes.tsv) 中的逻辑路径和新哈希为准。若目标来自其他版本，使用 [完整索引](01_FILES.tsv) 全量比较。按同一 URI 覆盖旧帧并刷新缓存，不要把角色或动作重复注册。只清理可以确认由旧版生成且已无引用的内容。

## 1　获取与还原

已有干净的交付仓库可执行 `git pull --ff-only origin main`。新环境可下载 [GitHub ZIP](https://github.com/ymcloud/Coast2D-skip-v24/archive/refs/heads/main.zip) 后进入 README 所在目录，或执行以下命令。

~~~sh
git clone --depth 1 --branch main https://github.com/ymcloud/Coast2D-skip-v24.git
cd Coast2D-skip-v24
python 02_restore.py verify
python 02_restore.py export ../Import-v43
~~~

使用 Python 3.9+。verify 校验 4,353 个文件的长度和 SHA-256，export 还原 4,156 个引擎文件。输出目录必须为新路径。只做导入时到这里即可。若需改源码或做回归，另用 Node.js 24 执行下列流程，依赖已附带，无需安装。

~~~sh
python 02_restore.py build ../Work-v43
python 02_restore.py test ../Work-v43
python 02_restore.py test-all ../Work-v43
~~~

build 会恢复模板和源码，执行构建并逐文件比对 Work-v43/Coast2D/Import。test 是一级回归，test-all 覆盖四档。修改前先完成基线对比。后续在 Work-v43/Coast2D 中用 `node build.cjs` 生成，用 `node mcp/simulate.mjs 149 1 1234` 测试。节点结构有变时将旧 Import 移到工作副本外再重建。离线报告预期 projectMatch=false、exportMatch=true。

## 2　两个运行入口与文件映射

| 文件 | 对接方式 |
|---|---|
| [01_FILES.tsv](01_FILES.tsv) | 无终端时按 UTF-8 TSV 读取，兼容 BOM。选 restore_as 以 Import/ 开头的记录，剥去这个前缀，把 file 指定的字节写入对应相对路径。校验大小和哈希，拒绝绝对路径、上跳与重名 |
| [03_Assets.tsv](03_Assets.tsv) | 3,267 张 PNG、77 个 OGG。保留透明通道、大小写和帧序号。若平台分配新 ID，以资源 URI 为键映射，动态拼接完路径后再解析 |
| [04_Nodes.tsv](04_Nodes.tsv) | 725 个静态节点。按路径、名称、ClassType、reflex 与 childrenIndex 恢复。目标编辑器可重排节点号 |
| [Runtime.lua](Runtime.lua) | 客户端 LocalScript，挂在 StartPlayer/StarterPlayerScripts/CoastUI。源码按 [CoastUI.lua](CoastUI.lua)、[UIAssets.lua](UIAssets.lua)、[Battle.lua](Battle.lua) 顺序合并，仅运行一次 |
| [Server.lua](Server.lua) | 服务端 Script，挂在 ServerScriptService/CoastPractice。对应源码 [CoastPractice.lua](CoastPractice.lua)，两份内容相同，只运行一次。禁止打进客户端 |
| [build.cjs](build.cjs) · [duel.cjs](duel.cjs) · [story.cjs](story.cjs) | 生成模板、战场与故事 UI。不能直接导入时按节点层级复原，保留 CoastHUD、透明输入区、锚点、层级和触摸穿透 |
| [scenario.lua](scenario.lua) · [simulate.mjs](simulate.mjs) | 仅供离线测试。Check 文件、依赖与模板不作为运行时游戏资源导入 |

### 权限、云存档和奖励

服务端创建 MainStorage 下的 CoastPracticeV1 事件。读写双边测试阵容时按引擎提供的用户身份隔离，使用 CloudService 的 global 区和 `coast_test_v1_<uid>`。原样保留两队编号、空位和宠物标志的 v1 编码、非法阵容拦截、并发限制及写后回读。测试阵容不授予正式持有权。

公开交付将模板 author 设为 0，服务端 fullRoster 留空。保留目标环境原有的私有授权配置。如需指定账号默认拥有 23 名角色，在目标服务端私有配置中按真实身份授权。模拟器只在内存测试夹具中使用虚构账号。普通玩家初始拥有凯亚、安柏、丽莎和芭芭拉。

故事进度在这份源工程中使用 CoreUI 的 GetGameData / SetGameData，键为 `coast26_<uid>_<saveId>`。这里的云服脚本只管测试阵容与授权查询。接手时须保留目标平台已有的权威结算，服务端校验身份、关卡开放、阵容、战果与最高档位，幂等发放奖励差额，客户端只展示返回值。不要用客户端传入的星数直接发奖。

## 3　角色与演出

- 共 23 名可编队角色。7 名 R、8 名 SR、8 名 SSR，另有 15 种只有生命条和普攻的 C 级怪物。图鉴按稀有度、职业、元素筛选，展示一级属性和待机动画。保留持有权限限制，无获取状态筛选、动作选择条或试用战。
- 相对旧版增加蒙德 SSR 迪卢克、琴、温迪、可莉，璃月 SR 行秋、香菱、凝光、瑶瑶，璃月 SSR 钟离、胡桃、魈、刻晴。角色映射按 Battle.lua 中的 heroes、soldiers、artNames 与技能分支还原。职业基准叠加专精，生命、攻击、防御还应用 C/R/SR/SSR 的 80/100/106/112% 稀有度倍率和等级成长。
- 每 0.05 秒一步，双方按攻速独立积累，满能量即放大招，同时就绪随机排队。演出冻结逻辑计时和其他行动，常速 1.1 秒，横幅再延续 0.30 秒，新横幅直接替换。琴满能量即可治疗，温迪同时作用于全体敌人，钟离石化期间目标灰度显示，解除后恢复。
- 复制 Battle/CutIn 下 69 张 320×272 透明头像和 7 张元素底图。角色键或 U1 至 U7 后接 _1、_2、_3。按 combat.bindCut 和 combat.drawCut 预载并播放，演出帧 1–5、6–18、19 以后依次显示三种表情。左右侧镜像图层，文字保持正向。保留胡桃、温迪眨眼，可莉闭眼笑等差异。角色图鉴头像使用 Story/Gallery。
- 双方上阵角色按需预载动作、特效、投射物和音频。缓存命中跳过。16 名 SR/SSR 各附 Voice 和 VoiceFast，R 不配台词。大招音效和语音分轨，允许台词延续到演出结束后，切换时压低上一条。倍速使用对应快版。
- 战斗测试在同一场地展示双方各四个角色位和一个宠物位，底部横向名单支持拖放和换位。正式队伍与测试阵容分开。战斗仅保留时间、倍速和跳过。跳过沿用战斗模拟并同步最终场上状态。

## 4　故事与主界面

启动先预载 229 项 UI 和首帧资源。图鉴切人时先隐藏旧图，再显示对应新首帧，后续待机帧逐步加载。退出游戏只在首页。检查返回键、按钮动画和音效。

世界卡片可直接拖动，点击侧卡居中，点击已解锁的中心卡进入。选中后背景渐变。进入提瓦特直接显示同一页的副本与关卡，顶部切国家时地图和关卡同步淡入淡出。关卡读 stages 动态数组，横滑浏览，保留唯一 saveId 和已存的关卡进度，不增加固定路线或单独副本选择页。

提瓦特七国各两关，满星 42。存活 1 到 4 人获胜依次对应 0 到 3 星。paid 为 0 表示未通关，1 到 4 代表已通关的四档。零星可解锁下一关，全关通关开放下一副本。探索百分比按最高星之和除以全部满星数向下取整。零至三星累计金币与晶石依次为 (100,0)、(150,5)、(200,10)、(300,20)，只发历史差额。

## 5　目标端验收

1. 检查客户端和服务端各启动一次。验证宽屏、窄屏、运行中改变分辨率、主页加载及默认 UI 屏蔽。
2. 分普通账号、授权账号试图鉴、正式队伍与拖放布阵。保存双边宠物后重登，测试非法编号、重复角色和跨账号隔离。
3. 用左右相同角色验证无串帧、头像表情正确、特效层级和石化恢复。核对双倍速语音、时停、连续横幅替换、跳过与正常结算的一致性。
4. 检查副本解锁、千关滚动、零星通关、先一星再三星、重复通关、保存失败和末关返回。分开报告本地模拟、目标端实机、云服验证结果，说明仍缺的接口。



## 6　交付核对

| 等级 | 逻辑秒 | 大招次数 | 离线检查项 |
|---:|---:|---:|---:|
| [1](Check_1.json) | 33.25 | 19 | 212 |
| [100](Check_100.json) | 33.15 | 19 | 200 |
| [10000](Check_10000.json) | 33.25 | 19 | 200 |
| [100000](Check_100000.json) | 33.25 | 19 | 200 |

固定采样步 149，随机种子 1234。1 级包含额外的首次加载失败重试和演出时序检查。

- [Runtime.lua](Runtime.lua) SHA-256 `713cb722aba8fc9f0591fb5813ba5275d5c9bd75c734529e967adc27192597a5`
- [01_FILES.tsv](01_FILES.tsv) SHA-256 `dce2b6913c3377d267e986009c42012faca7f10294e9451c53c3531962627dfa`
- [05_Changes.tsv](05_Changes.tsv) SHA-256 `9f71582f0dca56fb4b5e3626e12b344668e005a533cfe33bd36e68d0599f61b8`
