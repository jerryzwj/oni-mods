# 缺氧 Mod 合集 / ONI Mods

《缺氧》(Oxygen Not Included) 自用 Harmony 补丁型 mod 合集，共 13 个，附**一键下载安装脚本**：换电脑不用再手工拷文件，粘一行命令就装好。

- 适配游戏构建：**U60-766087**（`U60-766087-SCRPAN`）
- 安装方式：本地 mod（`mods\Local`），不依赖 Steam 创意工坊
- 全部为独立新增建筑或定点补丁，尽量不动原版建筑

---

## 一键安装

打开 **PowerShell**，粘贴这一行（下载后执行，最稳，Win10/11 自带的 PowerShell 5.1 和新版 7 都能跑）：

```powershell
$f="$env:TEMP\oni-install.ps1"; foreach($i in 1..5){ try{ irm https://raw.githubusercontent.com/jerryzwj/oni-mods/main/install.ps1 -OutFile $f -TimeoutSec 45; break }catch{ Start-Sleep 3 } }; powershell -ExecutionPolicy Bypass -File $f
```

> 国内直连 `raw.githubusercontent.com` 经常前一两次超时，所以上面这行自带 5 次重试；脚本内部下载每个文件也各有 4 次重试＋退避。已在两台电脑（PowerShell 5.1 / 7）实测通过。

或者纯管道版（注意末尾要去掉 BOM，否则会报 `Unexpected attribute 'CmdletBinding'`）：

```powershell
iex ((irm https://raw.githubusercontent.com/jerryzwj/oni-mods/main/install.ps1) -replace '^\uFEFF','')
```

脚本会自动搜索 `Klei\OxygenNotIncluded\mods\Local`、下载全部默认 mod、逐个做 SHA256 校验、覆盖安装并回读核验。

> **装之前先退出游戏**，否则 dll 被占用会覆盖失败。脚本会检测并提醒。

### 常用变体

先下载脚本，再带参数运行：

```powershell
irm https://raw.githubusercontent.com/jerryzwj/oni-mods/main/install.ps1 -OutFile "$env:TEMP\oni-install.ps1"

# 只看仓库里有什么，不安装
powershell -ExecutionPolicy Bypass -File "$env:TEMP\oni-install.ps1" -List

# 手动指定安装目录（自动搜索找错时用）
powershell -ExecutionPolicy Bypass -File "$env:TEMP\oni-install.ps1" -Path "D:\Documents\Klei\OxygenNotIncluded\mods\Local"

# 只装其中几个
powershell -ExecutionPolicy Bypass -File "$env:TEMP\oni-install.ps1" -Only RadiationTile,FilteredGasPump

# 游戏还开着，等它退出后自动装
powershell -ExecutionPolicy Bypass -File "$env:TEMP\oni-install.ps1" -Wait

# 连备选 mod 一起装
powershell -ExecutionPolicy Bypass -File "$env:TEMP\oni-install.ps1" -IncludeOptional
```

| 参数 | 作用 |
|---|---|
| `-Path` | 指定 `mods\Local` 完整路径，不填自动搜索 |
| `-Only` | 只装指定 mod，英文 ID 逗号分隔 |
| `-IncludeOptional` | 连备选 mod 一起装 |
| `-List` | 只列清单，不安装 |
| `-Wait` | 游戏在运行时等它退出（最多 10 分钟） |
| `-Branch` | 换分支，默认 `main` |

### 装完还要做三步

脚本**只放文件，不会替你改 `mods.json`**：

1. 启动游戏 → **设置 → 模组**
2. 勾选刚装的 mod
3. 按提示**重启游戏**，进存档生效

---

## Mod 列表

| ID | 名称 | 版本 | 说明 |
|---|---|---|---|
| `RadiationTile` | 辐射砖 | 1.3.1 | 能当水池壁的实心砖，不惧液压。岩石 / 金属矿 / 精炼金属 / 玻璃**任选一种** 100kg 建造，导热比热熔点跟随所选材料；持续释放辐射杀灭水中病菌 |
| `FilteredGasPump` | 筛选气泵 | 6 | 混气环境照常开工：取样格自动对准勾选气体，只抽那一种，别的气体原地不动；范围内没有目标气体才停机且不耗电 |
| `AirlockDoor` | 气密保温门 | 1 | 开门、关门**都**隔绝气体与液体，同时隔热 |
| `DigNoLoss` | 挖掘零损耗 | 1 | 挖掉的方块按原质量掉落，不再打五折 |
| `AllCrittersPlant` | 全员种植 | 1.6.0 | 所有小动物都会搬种子种植；60 秒轮询、种子落地静置 30 秒；支持在砖块上种植 |
| `AutoHarvestDrop` | 成熟自动掉果 | 1.0.0 | 植物成熟自动掉落收获物 |
| `WildPlantGrowth3x` | 野生植物快速生长 | 1.0.0 | 野生植物生长提速 |
| `SuperBattery` | 超级电池 | 1 | 电池容量大幅提升、几乎不漏电 |
| `Wire1000x` | 电线千倍耐压 | 1.0.0 | 电线负载上限 ×1000，不再烧线 |
| `BuildSpeed` | 快速建造 | 1.0.0 | 建造工时大幅缩短 |
| `DigSpeed` | 快速挖掘 | 1.0.0 | 挖掘工时大幅缩短 |
| `PerviousTile` | 通透砖 | 1 | 可通行 / 透气的砖块 |
| `GasPumpFilter` | 原版气泵筛选（**备选**） | 2 | 直接给原版气体泵加筛选。与 `FilteredGasPump` **二选一**，默认不安装 |

---

## 版本兼容性（重要）

这些 mod 是**针对 U60-766087 编译**的，不保证跨游戏版本可用。

`mod_info.yaml` 里的 `APIVersion: 2` / `minimumSupportedBuild: 500000` 只是声明，游戏只拿它跟构建号比大小，**不会**因为版本不匹配就拒绝加载——它会照常加载 dll，然后在打补丁那一刻才出问题。

失败分两种：

- **直接崩**：补丁目标方法被改名 / 改签名 / 删掉 → Harmony 找不到目标 → 启动时弹「似乎你的游戏出现错误了」，游戏会自动取消勾选相关模组。存档不会坏。
- **不报错但失效**：成员还在、语义变了。例如 `DigNoLoss` 按参数位置取值，参数顺序一变就会作用到错误对象。

按脆弱程度排：

| 风险 | Mod | 原因 |
|---|---|---|
| 最高 | `DigNoLoss` | 按**参数位置**取值 |
| 高 | `FilteredGasPump`、`AirlockDoor`、`BuildSpeed`、`WildPlantGrowth3x`、`AllCrittersPlant`、`AutoHarvestDrop` | 补丁私有方法 / 构造函数，靠字符串名定位 |
| 中 | `DigSpeed`、`Wire1000x`、`SuperBattery`、`RadiationTile`、`PerviousTile` | 反射查找或依赖 `TUNING` 常量、模板方法签名 |

**建议**：保留一份验证过能跑的游戏目录，想试新版本另开目录并存。同分支小热修通常没事，跨大更新风险明显上升。真换了版本，先在模组界面全部取消勾选，再逐个开启定位。

---

## 手动安装

不想跑脚本，就直接下 `mods/<ID>/` 整个文件夹（三个文件：`<ID>.dll`、`mod.yaml`、`mod_info.yaml`），放进：

```
<我的文档>\Klei\OxygenNotIncluded\mods\Local\<ID>\
```

然后同样进 设置 → 模组 勾选并重启。

---

## 仓库结构

```
oni-mods/
├── install.ps1        一键安装脚本
├── manifest.json      mod 清单（含每个文件的 size 与 sha256，脚本据此校验）
├── mods/
│   ├── RadiationTile/
│   │   ├── RadiationTile.dll
│   │   ├── mod.yaml
│   │   └── mod_info.yaml
│   └── ...            其余 12 个同构
└── README.md
```

## 更新 mod 后怎么同步

改完源码重编译，把新的三件套覆盖到 `mods/<ID>/`，重新生成 `manifest.json` 里的 `size` / `sha256`，推上去。其它电脑重跑一次一键命令即可，脚本会覆盖旧版本。
