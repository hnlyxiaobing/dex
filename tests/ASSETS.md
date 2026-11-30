# dex · 测试样本清单（tests/ASSETS.md）

> 本文件登记本仓库 `tests/fixtures/` 与测试代码内嵌的**全部 DEX 样本**：来源、生成方式、
> SHA-256 与 `dexdump` 规范化口径。哈希均为实测值，克隆本仓库后可自行复核
> （`Get-FileHash tests\fixtures\*.dex -Algorithm SHA256`）。
> 黄金期望值**内嵌于测试代码**（`fixtures_test.mbt` 等文件中 `GOLDEN-BEGIN/END` 标记的常量），
> `moon test` 即回归；不依赖仓库外的任何脚本或黄金文件。
> 资产门禁 `python tools/check-assets.py` 会校验本表与 `tests/fixtures/` 的双向一致性
> （每个文件有登记行、SHA-256 吻合、来源不含「待核」）。

## 1. 样本总表（tests/fixtures/ 与内嵌样本）

| 文件 | 字节 | SHA-256 | 来源 | 生成 / 提取方式 | 主要用途 |
|---|---|---|---|---|---|
| `tests/fixtures/fx-anno.classes.dex` | 2848 | `20074326438baf87e2e3e613cdb7c896f1722bb8a411c0e730d5daab5f6b9709` | **受控自建**（源码 `tests/src/FxAnno.java`，Apache-2.0 同许可） | `tests/build-anno.ps1`：javac 21.0.9 `--release 11 -parameters` + d8 8.6.2-dev `--min-api 21`（Android build-tools 35.0.0）；**可复现** | L1 注解/静态初值语义：EnclosingMethod `VALUE_METHOD`、InnerClass `VALUE_NULL`、MethodParameters 名字数组、RUNTIME 形参注解、`static_values` 字符串初值 |
| `tests/fixtures/fx-dyn.classes.dex` | 3480 | `d43f6efea05aa7811b27a73984e8a100fb2dfe2e1bd38667b73977f4c26393b7` | **受控自建**（源码 `tests/src/FxDyn.java`） | `tests/build-dyn.ps1`：javac 21.0.9 + d8 8.6.2-dev，`--min-api 26 --no-desugaring`；**可复现**（同一字节亦以字面量内嵌于 `invoke_test.mbt`） | DEX 038+ 指令组：method_handles / call_site 表、`0x15`/`0x16` encoded_value、`0xFA–0xFF` 指令解码与标注 |
| `tests/fixtures/fx-multidex.classes.dex` | 2116 | `936243aa417429b480ea4a1fbabc5a6bbf548cfaa7d4d06d74b5efe1d2e9e905` | **受控自建**（`fx.multi.*` 源码；开发期 javac/d8 构建） | javac + `d8 --min-api 21` 产出 `classes.dex`；**生成链未入库，不可克隆后复现**（源码与构建脚本未随仓库分发） | 多 dex 桶 1（`FxIface`/`FxMain`/`FxMultiA`/`FxMultiB`）：黄金差分 / xref 黄金 / 畸形派生母本 |
| `tests/fixtures/fx-multidex.classes2.dex` | 1640 | `a6fd65c95aa7df9ec049a44f489572df582e37af4ea231564f723171d2540219` | 同上，桶 2（`FxMultiC`/`FxMultiD`） | 同上（`fx.multi.sec.*` 单独编译为 `classes2.dex`）；**不可克隆后复现** | 多 dex 桶 2：黄金差分 / xref 黄金 |
| `tests/fixtures/motionshell.classes.dex` | 3148 | `1aa28165a8b24338b218c64d52b47ea94a5cf7643e90f51c69013080d51ac3a9` | **受控自建**（开发期 `motionshell.apk`，APK SHA-256 `c17abaf04acea755115a257f0d3800a452774d177ae7ecab3b20682e687ebd0b` 的 `classes.dex` 条目） | 从该 APK ZIP 条目提取（提取字节与条目字节逐字节相等）；**生成链未入库，不可克隆后复现** | L1/L2 真实编译产物形态：解析黄金差分 / xref 黄金 |
| `tests/fixtures/edge-dex-truncated-512.dex` | 512 | `be03b400be88500e1876d95fb298a6d519bbe52c3a98550252385c023055c778` | 程序化派生（非独立来源） | 取 `fx-multidex.classes.dex` 前 512 字节截断（命令见 §3）；**可复现** | 畸形/错误路径（截断必须报 `DexError` 而非 panic） |
| 内嵌样本 `AnnoSample`（字面量内嵌于 `dex_sem_annotations_test.mbt`） | 4264 | `16dbf2d6cb0c56a09312af1a1d22ef955fa74c7873a95d326124b4751bc52d0d` | **受控自建**：`AnnoSample.java`（注解全类型值与静态初值的最小样本），非第三方 | 开发期 javac 21 `--release 8` + d8（build-tools 35.0.0）生成 `classes.dex`，以字面量内嵌测试代码；**源码未入库，不可克隆后复现**，但字面量可重组后复核哈希 | 注解 / 常量值 / 操作数语义黄金：`encoded_value` 全 **18** 类型（含 MethodType / MethodHandle）、AnnotationDefault、Signature、InnerClass、MemberClasses、字段/方法/参数注解目录、`static_values` 全值 |

> 说明：
> - 全部样本均为**受控自建或程序化派生**，不含任何第三方应用二进制；「可复现 / 不可复现」
>   指能否凭仓库内源码 + 脚本重新构建出**逐字节相同**的产物。
> - `fx-anno` / `fx-dyn` 的源码与构建脚本随仓库入库，属「可复现」；`fx-multidex` /
>   `motionshell` / `AnnoSample` 为开发期受控产物，哈希已登记但生成链未入库，属「不可克隆后复现」。
> - 工具链版本（构建期实测）：javac 21.0.9、d8 8.6.2-dev（Android build-tools 35.0.0）、android-35。
> - 2026-11-30 变更：原 `tvshell-debug.classes.dex` 因**来源待核**（非自产、无权利依据）已全量移除，
>   其承担的注解 / 静态初值断言点由受控自建样本 `fx-anno.classes.dex` 等价替代（见
>   `docs/CHANGELOG.md` 0.1.1 条目）。

## 2. `dexdump` 规范化口径（黄金期望值的来源与形状）

黄金期望值取自 Android build-tools `dexdump`（开发期使用 35.0.0）对同一样本的输出，经规范化后
**内嵌**为测试常量。规范化原则：**只保留结构化字段**，去掉 `(line=N)`、`(Raw: …)`、时间戳、
绝对路径等易变文本，使文本逐行可比。

两种黄金记录行格式（与 `fixtures_test.mbt` 的 `fx_canon_dex` / `fx_canon_xref` 渲染同构）：

1. **解析黄金（dexparse 口径）**：
   - `HDR|<key>|<value>`：`magic`（如 `'dex\n035\0'`）、`checksum`（8 位 hex）、
     `signature`（首 2 字节 + `...` + 末 2 字节短写）、`file_size`、`header_size`、
     `string_ids_size`、`type_ids_size`、`proto_ids_size`、`field_ids_size`、
     `method_ids_size`、`class_defs_size`；
   - `STR|<i>|<text>`：字符串池全量；
   - `CLZ|<desc>` + `MTH|<cls>|<name>|<proto>|0x<flags>`：按类交错，类内 direct → virtual；
   - `OPS|<cls>|<name>|<proto>|<n>|<m0> <m1> …`：**全方法 opcode 序列**——每个类每个方法
     （含 code-less 方法，`n=0` 空序列）的全量指令助记符序列；工具侧从 `dexdump -d` 逐方法
     代码块抽取，解析侧由 `@dex.parse` 的 `MethodDef.code.insns[].mnemonic` 渲染。
2. **xref 黄金**：`XREF|<caller_ref>|<offset>|<kind>|<target_ref>`——
   - `caller_ref` / `target_ref` 为 smali 风格引用名（`Lcls;->name(params)ret` /
     `Lcls;->name:type`，由 `method_ref_name` / `field_ref_name` 渲染）；
   - `offset` 为十进制 code-unit 偏移；`kind` 为固定九标签
     （`call-virtual|call-super|call-direct|call-static|call-interface|field-read-static|
     field-write-static|field-read-instance|field-write-instance`）；
   - 排序 = class_def 序 → direct → virtual × caller 内 offset 升序；无访问点 = 空输出。

**三方一致（交叉恒等式）口径**：工具侧 `dexdump` 抽取 = 解析侧渲染 = xref 索引，三者一致——
每条 `invoke-` / `iget-` / `iput-` / `sget-` / `sput-` 指令行 ↔ 一条 `XrefSite`，四元组
（caller 引用名、code offset、kind、target 引用名）两侧一致。开发期曾以差分脚本做
"工具侧 ↔ 黄金 ↔ 解析侧"**三方差分**；该差分曾抓出 `class_data_item` 的 `method_idx_diff`
未分段复位的真实缺陷（记录见 `docs/ARCHITECTURE.md` §5 D3 分段复位防回归律）。**黄金期望值现已内嵌测试代码，
`moon test` 即回归**；三方差分的方法与结论仅作口径说明保留，不依赖仓库外脚本。

2026-11-30 复核：对 `fx-anno.classes.dex` 重新执行 `dexdump -f -d -a` 并按上表规范化，
输出与 `fx_canon_dex` / `fx_canon_xref` **逐字节相同**（fx-anno 的 dexparse 与 xref 黄金即由该口径产出）。

## 3. 派生与生成命令（可复现）

```powershell
# edge-dex-truncated-512.dex：程序化派生（截断 512 B），与测试内断言字节一致
$dex = [IO.File]::ReadAllBytes('tests/fixtures/fx-multidex.classes.dex')
[IO.File]::WriteAllBytes('tests/fixtures/edge-dex-truncated-512.dex', $dex[0..511])

# fx-anno.classes.dex：受控构建链（需 javac + d8 + android.jar）
powershell -File tests/build-anno.ps1           # 比对：与入库产物逐字节一致则输出 OK

# fx-dyn.classes.dex：受控构建链（需 javac + d8 + android.jar）
powershell -File tests/build-dyn.ps1
```

- `fx-anno`：`javac 21 --release 11 -parameters -encoding UTF-8 -cp android.jar FxAnno.java` 后
  `d8 --min-api 21 --lib android.jar --output . FxAnno*.class`（Android build-tools 35.0.0），
  产出 `classes.dex`（2848 B）复制为 `tests/fixtures/fx-anno.classes.dex`。
- `fx-dyn`：`javac 21 --release 11` + `d8 --min-api 26 --no-desugaring`，产出 3480 B。
- `tests/work/` / `tests/work-anno/` 为构建链的临时工作区（`.gitignore` 排除、不入库），
  仅存放构建中间产物。
- `fx-multidex` / `motionshell` / `AnnoSample`：开发期受控产物，**生成链未入库**，
  可用本表 SHA-256 校验一致性，但无法凭仓库内容重建。

## 4. 未入库第三方样本

开发期另对若干真实第三方 APK 的 DEX 做过 `dexdump` 差分复核——**许可不明、未入库**
（其二进制不随仓库分发，故本仓库不登记其内容，仅在此声明）。真实第三方样本的本地差分只允许
「仓库外本地路径 + SHA-256 登记 + 显式 SKIPPED」，`moon test` 通过计数永不包含此类结论。

## 5. 资产门禁

```bash
python tools/check-assets.py
```

校验项（任一不满足即退出 1）：`tests/fixtures/` 下每个文件在 §1 有登记行；实测 SHA-256 与
登记值一致；登记行的「来源」列不含「待核」等未决表述。CI 的 Gate 6/6 执行该脚本。
