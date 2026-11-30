# dex 架构与测试体系

> 文档边界声明：本文件是架构、设计不变量、公开契约与测试体系的唯一来源；逐条验收证据与发布/冻结留痕见 `docs/ACCEPTANCE.md`，变更历史见 `docs/CHANGELOG.md`，测试样本登记与黄金口径见 `tests/ASSETS.md`。不重复记录验收命令、发布记录与历史裁决。

## 1. 定位与正确性

本库的数学形态是纯值化映射：`Bytes → (结构事实值, 原始字节, 校验结论) | DexError`——把单 DEX 字节流解析为「结构在哪 + 值是什么 + 可信吗」，不产出下游语义结论。正确性不可约简为六条断言：

| # | 断言 | 含义 | 主承载层 |
|---|---|---|---|
| A1 | 寻址忠实 | 表索引 / 偏移 / 指令流顺序 / uleb128 diff 与 DEX 规范一致 | L0 + L2 |
| A2 | 完整性 fail-closed | 可校验项不一致必被报告；未校验 ≠ 通过 | L1 + L4 |
| A3 | 边界纯净 | 只输出声明的值类型；不产出下游语义结论 | L0 + L5 |
| A4 | 输入安全 | 任意畸形输入不 panic / 不越界 / 内存有界 | L1 截断扫描 |
| A5 | 契约稳定 | API 签名 / CLI 记录行 / 退出码与文档一致，变更只加法 | L5 + L2 |
| A6 | 平台等价 | wasm 与 native 同输入同输出 | 双目标 `moon test` |

设计推论：A1/A2 靠性质测试与穷举扫描；A2 靠恒等式断言与错误簿记；A4 靠截断扫描、变异语料与边界值；A5/A6 靠门禁与双目标差分。

## 2. 设计不变量

- **API 冻结、纯加法**：`pkg.generated.mbti` 与 `cmd/main/pkg.generated.mbti` 是冻结基线，只允许新增 pub fn / struct / enum / trait；禁止给既有 `pub(all)` struct 加字段；冻结枚举（`DexVersion` / `TableKind` / `IndexKind` / `XrefKind` / `MethodHandleKind` / `EncodedValue` / `AnnotationVisibility` / `DexError`）禁止加变体。语义变更必须走新函数、新类型防火墙，旧 API 语义永不改变。
- **加法三件套**：快照随源码同提交且 diff 纯加法 + `docs/CHANGELOG.md` 登记 + CI 快照门禁绿，缺一不可合入。
- **DexError 9 变体冻结**：`UnexpectedEof / BadMagic / UnsupportedVersion / BadTableOffset / InvalidIndex / InvalidInstruction / BadCodeItem / BadDebugInfo / MultiDexNotMerged`，禁止新增。解析失败只复用这 9 个；校验结论用值字段表达（如 `signature_ok` 返回 Bool）。
- **零第三方依赖**：库只依赖 `moonbitlang/core`；CLI 另用 core 内包 `async/fs` / `compress/flate` / `env`；SHA-1 与 CRC-32 均为纯 MoonBit 自实现；CI 不出现 `moon update`。
- **语义防火墙 / 值化**：`signature_ok` 不在 `parse` 路径调用（signature 不符不影响 parse 结果）；`build_xref` 输出冻结，扩展引用走独立类型族 `build_xref_ext`；新视图不改旧 API 输出（防火墙律）。
- **边界（非目标）**：不做 Java 反编译 / CFG / 数据流分析；不实施 Multi-DEX 合并——`DexFile` 是单 DEX 的完整自洽解析单元，索引空间封闭于自身，`MultiDexNotMerged` 显式拒绝多 dex 拼接 / 容器输入，跨 DEX 编排属下游工具职责；不解释 hiddenapi 位（access_flags 高 16 位按原始值输出）；不做 OAT/VDEX、写回、反射 / MethodHandle 运行时目标 / JNI 推断。
- **许可红线**：第三方 APK/.dex 永不入库；真实差分只允许「仓库外本地路径 + SHA-256 登记 + 显式 SKIPPED」，且永不进入通过计数。
- **门禁全绿才可合入**；`#skip` / SKIPPED 不得写成通过。

## 3. 分层与模块地图

依赖方向：`cmd/main`（CLI）→ `hnlyxiaobing/dex`（库）→ `moonbitlang/core/*`；`tools/` 与测试为旁挂脚本 / 用例，不构成库依赖。测试文件按 §6 分层组织。

| 层 | 文件 | 职责 |
|---|---|---|
| 库 | dex.mbt | 核心类型与入口：`DexVersion` / `TableKind` / `DexFile` 等结构、`DexError`、`parse`、`disasm`、`Disassembler` trait、`MethodHandle` 别名 |
| 库 | parse.mbt | header 校验（035–041、adler32 fail-closed、ZIP 魔数 / 尾随拼接拒绝）、六表解析、class_data diff 分段复位（D3） |
| 库 | instr.mbt | 指令表与 code_item 解码（含 0xFA–0xFF 六条指令） |
| 库 | operand.mbt | 结构化操作数与名字解析：`instruction_operands`、`*_ref_name`、`resolve_ref_name` |
| 库 | semval.mbt | `EncodedValue` 18 变体与注解数据结构的解码 |
| 库 | annot.mbt | 注解目录四类 + `AnnotationsIndex` O(1) 批量索引 |
| 库 | invoke.mbt | `method_handles` / `call_sites` 定位与名字解析 |
| 库 | xref.mbt | `build_xref`：九 kind 调用 / 字段 site 索引 |
| 库 | xref_ext.mbt | `build_xref_ext`：0xFA–0xFD 四种扩展引用 site |
| 库 | disasm.mbt | smali 风格反汇编的渲染实现 |
| 库 | payloadview.mbt | `array_payload_view` 元素切片视图 |
| 库 | debugview.mbt | `debug_info_view` 状态机展开 |
| 库 | maplist.mbt | `map_items` 结构化视图 |
| 库 | catchview.mbt | `catch_handlers` 多类型 handler 视图 |
| 库 | sha1.mbt | `signature_ok`（纯 MoonBit SHA-1） |
| CLI | cmd/main/main.mbt | dex-cli：子命令 / 参数解析 / 退出码 0-1-2 / JSON 组装 |
| CLI | cmd/main/render.mbt | 记录行渲染（summary / norm / xref 三视图） |
| CLI | cmd/main/zipmin.mbt | 宽松 ZIP 读取器：Store/Deflate、aapt2 padding、CRC-32 校验、ZIP64 显式拒绝 |
| CLI | cmd/main/util.mbt | `--method` 越界校验等辅助 |
| 工具 | tools/check-assets.py | 资产门禁（fixture ↔ `tests/ASSETS.md` 双向一致 + SHA-256） |
| 工具 | tools/gen-large-dex.py | 合成大 DEX 生成器（4000 类 / 6000 串） |
| 工具 | tools/bench-dex.ps1 | 性能合成门禁（阈值 summary 5 s / norm 10 s） |
| 测试 | tests/ | fixtures、受控构建链（src + build-*.ps1）、ASSETS.md |

根包测试文件：dex_test / dex_wbtest / dex_sem_annotations_test / dex_sem_consts_test / dex_sem_operand_test / fixtures_test / fixtures_malformed_test / xref_test / xref_ext_test / invoke_test / invoke_wbtest / maplist_test / payloadview_test / debugview_test / catchview_test；CLI 白盒：cmd/main/cli_wbtest.mbt、cmd/main/zipmin_wbtest.mbt。

## 4. 公开 API 与错误契约

公开 API 以 `pkg.generated.mbti` 为准（`moon info` 生成，禁手工编辑），按族概览：

- 解析与结构：`parse`、`DexFile`（六表字段 + version / checksum / signature / map_list）及 `classes` / `code` / `methods` / `strings` 查询
- 名字解析：`string_ref_name` / `type_ref_name` / `field_ref_name` / `method_ref_name` / `proto_name` / `resolve_ref_name` / `instruction_ref_name` / `method_ref_of`
- 注解与静态值：`annotations_index` / `class_annotations` / `annotation_set` / `annotation_item` / `encoded_array` / `static_values`，`EncodedValue` 18 变体
- 引用索引：`build_xref`（`XrefIndex` 六种查询）+ `build_xref_ext`（`XrefIndexExt` 三种查询）
- DEX 038+ 结构：`method_handles` / `call_sites` 与对应名字解析
- 结构视图（纯加法演进）：`map_items` / `debug_info_view` / `array_payload_view` / `catch_handlers`
- 完整性：`signature_ok`（仅格式完整性，不承担 APK 签名验签）
- 反汇编：`disasm` + `pub trait Disassembler`；别名 `pub type MethodHandle = Int32`

库内无弃用 API；发布层面 0.1.0 已弃用（见 `docs/ACCEPTANCE.md` §5）。错误契约：所有解析失败经 `DexError` 值化返回，不 panic；checksum 不符复用 `BadMagic` 是冻结的既有口径；新视图复用既有变体，错误消息携带上下文：

- `map_items`：短输入 / map_off 越界 / 截断 → `UnexpectedEof`；unused 非 0 / size 为负 / offset 越界 → `BadTableOffset(MapList, …)`；map_off=0 → 空数组（map_list 可选）
- `debug_info_view`：截断 / 坏 uleb/sleb / 保留 opcode 0x0B → `BadDebugInfo`；名字/类型索引越界 → `InvalidIndex`
- `array_payload_view`：ident 非 0x0300 / size 溢出 / width=0 / 数据截断 → `BadCodeItem(code_off, …)`
- `catch_handlers`：越界 / 坏 uleb/sleb → `BadCodeItem(list_off, …)`

CLI 契约（cmd/main，冻结）：记录行前缀 `HDR|` `STR|` `CLZ|` `CLSM|` `FLD|` `MTH|` `ANN|` `SVC|` `OPS|` `XREF|` `MREF|` `DEX|`（`--view norm` 输出 HDR+STR+CLZ/MTH+OPS，`--view xref` 输出 XREF 行）；退出码 `0` 成功 / `1` 解析或 I/O 错误（含 APK 条目 CRC/解压失败整体拒绝）/ `2` 用法错误（未知选项、缺参数、`--method` 越界、对 .dex 用 `--entry`）。

## 5. 关键口径与防回归律

- **版本接受边界**：header 版本 035 / 037 / 038 / 039 / 040 / 041 接受，其余抛 `UnsupportedVersion`。仓库内样本均为 035，**039–041 特有布局未经样本验证**——版本接受由合成 header 测试（dex_test.mbt「DEX 版本：039/040/041 header 接受并映射枚举」）钉住，本声明不得删除。
- **D3 分段复位防回归律**：`class_data_item` 的 field_idx / method_idx 的 uleb128 diff 必须在 static/instance、direct/virtual 分段处各自从 0 累加（与 AOSP libdex 一致），不得跨段连续累加。该缺陷曾由真实样本黄金差分抓出（P0）；黄金期望内嵌 fixtures_test.mbt，`moon test` 即回归，任何改动 class_data 解析的实现必须过真实样本黄金差分。程序化 fixture 与实现可能互相印证同一错误假设，真实工具产出的黄金差分是唯一可靠对照。
- **xref 口径**：`build_xref` 九 kind（call-virtual / call-super / call-direct / call-static / call-interface、field-read/write-static、field-read/write-instance），排序 = method_ref 升序 × offset 升序；`build_xref_ext` 另覆盖 0xFA–0xFD 四种（InvokePolymorphic{,Range} / InvokeCustom{,Range}），invoke-custom 的 target 记 call_site_idx，0xFE/0xFF const 族不产 site。
- **hiddenapi**：access_flags 高 16 位（blocked / greylist / max-target-* 等）是 ART 运行时注入的约定，非 DEX 格式规范——不解释、不映射、不声明枚举。
- **dexdump 黄金规范化口径**：只保留结构化字段（去掉 `(line=N)`、`(Raw: …)`、时间戳、绝对路径等易变文本）；signature 渲染为前 2 字节 + `...` + 末 2 字节；hex 小写定宽；norm 口径 HDR+STR+CLZ/MTH+OPS 与 XREF 四元组逐行一致。全文见 `tests/ASSETS.md` §2。
- **性能合成门禁**：`tools/gen-large-dex.py` 合成 4000 类 / 6000 串 DEX，`tools/bench-dex.ps1` 阈值 summary 5 s / norm 10 s（2026-11-30 本机实测 322 ms / 96 ms）；bench 不挂 CI（共享机型时间抖动）。
- **APK 输入语义**：自动收集 `classes*.dex` 逐条目输出（不合并），每段以 `DEX|<条目名>` 开头；`--entry <name>` 只处理指定条目；任一被选条目 CRC-32 不符 / 解压失败即整体拒绝（无部分输出）；ZIP64 显式拒绝；对 .dex 用 `--entry` 属用法错误（退出码 2）。

## 6. 测试体系

**分层**：

| 层 | 内容 | 承载 |
|---|---|---|
| L0 | 单元与程序化 fixture（builder 体系，每个 pub fn 的行为样例） | dex_test.mbt 等 |
| L1 | 性质与变异（截断扫描 / 位翻转 / 边界值；只允许 9 个 DexError 变体、无 panic） | fixtures_malformed_test.mbt 等 |
| L2 | 受控黄金差分（tests/fixtures/*.dex + 内嵌 GOLDEN 常量） | fixtures_test.mbt |
| L3 | 外部 oracle 差分（dexdump，开发期本地可选） | SKIPPED 纪律 |
| L4 | CLI 场景 E2E（三视图 + --json + 退出码矩阵） | cmd/main 白盒测试 |
| L5 | 元契约门禁（快照 diff、双目标、错误簿记、引用实存性） | .github/workflows/ci.yml |
| R | 真实样本本地 runner（仓库外路径 + SHA-256 门禁 + 显式 SKIPPED） | 未入库 |

断言 × 层承载：

| 断言 | 主承载层 | 辅助层 |
|---|---|---|
| A1 寻址忠实 | L0 + L2 | L3（dexdump 黄金）、L1（变形律） |
| A2 fail-closed | L1（位翻转/畸形桶） | L0（错误簿记）、L4（拒绝场景） |
| A3 边界纯净 | L0（恒等式） | L5（快照冻结）、L2 |
| A4 输入安全 | L1（截断扫描/变异） | L0（边界值）、L4（安全拒绝 E2E） |
| A5 契约稳定 | L5（快照门禁） | L2（记录行黄金）、L4（退出码矩阵） |
| A6 平台等价 | L5（双目标差分） | L0（wasm/native 各跑一遍） |

**fixture 体系**：6 个文件 fixture（fx-anno / fx-dyn / fx-multidex.classes{,2} / motionshell / edge-dex-truncated-512）+ 内嵌样本 AnnoSample。可复现：fx-anno（tests/src/FxAnno.java + tests/build-anno.ps1）、fx-dyn（tests/src/FxDyn.java + tests/build-dyn.ps1）、edge-dex-truncated-512（程序化派生）；哈希登记但生成链未入库：fx-multidex×2、motionshell、AnnoSample。全部受控自建 / 程序化派生，无第三方二进制。

**恒等式**（语义契约）：I1 `parse` 成功 ⇒ adler32 已通过，`signature_ok` 独立不干扰 parse；I2 `EncodedValue` 解码宽度与规范对齐；I3 xref 排序与 site 域冻结；I4 `AnnotationsIndex` 批量查询 == 逐类重建；I5 `catch_handlers` 的 pairs[0].0 == 旧 catch_type_index；I6 `debug_info_view.line_start` == 流头 line_start；I7 `array_payload_view` 元素长度 / 宽度恒等；I8 CLI norm 记录行与库 API 渲染同源。

**#skip 清单（3 条，永不计入通过）**：

- fixtures_test.mbt「golden dex phone-1.6.0 [SKIPPED: 第三方样本未提取]」
- fixtures_test.mbt「dex L3 device [SKIPPED: 本轮不执行真机测试]」
- fixtures_malformed_test.mbt「dex malformed: 未知 chunk [SKIPPED: DEX 无 chunk 概念]」

计数纪律：`#skip` 不计入通过计数，`moon test --include-skipped` 才执行且结果单独报告；测试过滤串以 `*` 结尾防假绿；bench 有行数下限断言防「输出为空也算快」。

**当前计数（2026-11-30 实测）**：`moon test` → Total tests: 144, passed: 144, failed: 0（另 3 条 `#skip` 单列）；资产门禁 `python tools/check-assets.py` → PASSED (6 fixture(s))。

## 7. 构建、CI 与复验入口

CI（.github/workflows/ci.yml）由 push / pull_request / workflow_dispatch 触发，在 ubuntu-latest 上按序 fail-closed 执行六道门禁：

1. `moon check --deny-warn`
2. `moon build`
3. `moon test`
4. `moon fmt --check`
5. `moon info` && `git diff --exit-code -- pkg.generated.mbti cmd/main/pkg.generated.mbti`（快照与源码一致）
6. `python3 tools/check-assets.py`（资产门禁）

工具链策略：显式安装官方 latest（版本化产物不可下载），打印实际版本供追溯，不静默回退；库 `preferred_target = "wasm"`，门禁全部在 wasm 后端执行，`moon test` 不需要 native 工具链。

- 双目标（A6）：本地 `moon test` 与 `moon test --target native` 各跑一遍。
- native CLI 与性能脚本不入 CI（共享机型时间阈值抖动），保持本地 / 显式调用门禁定位。

本地复验（仓库根，串行）：

```powershell
moon check --deny-warn
moon build
moon test
moon fmt --check
moon info
git diff --exit-code -- pkg.generated.mbti cmd/main/pkg.generated.mbti
python tools/check-assets.py
```

2026-11-30 基线：六门禁全部 EXIT 0；工具链 moon 0.1.20261126 (ccd306a 2026-11-26) / moonc v1.0.0-rc1+3c0520448 (2026-11-26) / moonrun 0.1.20261126。

## 8. 文档与维护规则

| 文件 | 唯一职责 |
|---|---|
| README.md | 使用者入口：定位 / 能力 / 安装 / 示例 / 复验 / 发布 |
| README.mbt.md | mooncakes 包页指针（≤8 行） |
| docs/ARCHITECTURE.md | 本文件：架构 / 契约 / 测试体系 |
| docs/ACCEPTANCE.md | 验收逐条自证（R0–R9）与发布 / 冻结留痕 |
| docs/CHANGELOG.md | 变更簿记（加法性 API 变更必须登记，与快照同提交） |
| tests/ASSETS.md | fixture 登记与 dexdump 黄金口径 |

维护规则：

- 新增 pub API ⇒ 同提交附测试 + `docs/CHANGELOG.md` 登记 + 快照纯加法
- 新增解析路径 ⇒ 必须进畸形 / 截断语料扫描（只允许 9 个 DexError 变体，无 panic）
- fixture 哈希变更 ⇒ `tests/ASSETS.md` 登记行 + 黄金常量同提交更新
- 文档与代码同提交、同门禁：`.mbti` 零 diff，门禁行为不变
- 「通过」表述须可复验（命令 + 日期 + 计数）；SKIPPED 永远单列，不得写成通过
