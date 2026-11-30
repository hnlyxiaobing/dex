# dex · 变更记录（CHANGELOG.md）

> 本文件登记影响公开面 / 行为 / 证据链的变更。加法性 API 变更必须在此留一条，且与
> `pkg.generated.mbti` 快照在同一次提交。条目按时间倒序。

## 2026-11-30 · 0.1.4 发布记录（文档口径一致性修复）

| 项 | 值 |
|---|---|
| 发布源提交 | `71f846170f6d5079f977f3c31ed960d1f2a0766e`（`chore(release): bump version to 0.1.4`），标签 `v0.1.4`（tag 对象 `5e255d37fb19ce8a2bb18113f65928f3b97f9c27`） |
| 发布包 | `hnlyxiaobing/dex@0.1.4`：63 文件 / 208,460 B / SHA-256 `4f7a668f57e4b48de8b6d7a5a05114c02c787a0e2fc4cd78b07792d56652caed` |
| 下载复核 | GET `https://download.mooncakes.io/user/hnlyxiaobing/dex/0.1.4.zip` → HTTP 200；下载包与本地 `moon publish` 产物 SHA-256 逐字节一致 |
| 安装复核 | 干净临时项目 `moon add hnlyxiaobing/dex@0.1.4` 解析到 0.1.4，EXIT 0 |
| 变更范围 | 旧版 0.1.0 残余风险披露精确化 + `moon.mod` / `README.md` 版本升级；源码 / 测试 / 资产逐字节不变（`moon test` 144/144） |
| 旧版状态 | 0.1.3 / 0.1.2 / 0.1.1 保持可用；0.1.0 已弃用（直链仍可下载的风险已在 `docs/ACCEPTANCE.md` 如实披露） |
| 冻结 | 最终 HEAD 为纯留痕提交（发布源始终为 `v0.1.4` / `71f8461`）；HEAD == origin/master |

## 2026-11-30 · 0.1.3 发布记录（docs-only 重新发布）

| 项 | 值 |
|---|---|
| 发布源提交 | `8397bfeaa0f126bc31b4abc5875c750390d9ec85`，标签 `v0.1.3`（tag 对象 `af525fe44c0ef3d728ebc3e4e160bc067003f10d`） |
| 发布包 | `hnlyxiaobing/dex@0.1.3`：63 文件 / 207,453 B / SHA-256 `8647148ebce88303b949a61f7eba1bc5112d30c45eb677bd382470ab2f347c2f` |
| 下载复核 | GET `https://download.mooncakes.io/user/hnlyxiaobing/dex/0.1.3.zip` → HTTP 200；字节哈希与本地打包一致；包内含新文档套件、无已删文档/临时产物 |
| 安装复核 | 干净临时项目 `moon add hnlyxiaobing/dex@0.1.3` 成功，`moon check --deny-warn` EXIT 0 |
| 旧版状态 | 0.1.2 / 0.1.1 保持可用；0.1.0 已弃用 |
| 冻结 | 最终 HEAD 为纯留痕提交（发布源始终为 `v0.1.3`/`8397bfe`）；HEAD == origin/master；工作树洁净；云端 ci 全绿 |


## 2026-11-30 · 0.1.3：文档收敛（架构文档 + 验收自证 + README 收敛）

| 项 | 值 |
|---|---|
| 日期 | 2026-11-30 |
| 工作包 / 范围 | docs-only：按 apk 文档套件收敛 |
| 新增 pub 声明 | **无**（两处 pkg.generated.mbti 零 diff） |
| 快照 diff 结论 | 零 diff（纯文档/注释） |
| 测试增量 | **144/144 不变**（3 个显式 `#skip` 不计入） |

- 新增 `docs/ARCHITECTURE.md`（定位与 A1–A6、设计不变量、模块地图、API/错误契约、关键口径、测试体系、CI、维护规则）与 `docs/ACCEPTANCE.md`（R0–R9 逐条自证、能力兑现、三段测试口径、工具链、发布/冻结留痕）。
- 删除 `docs/2026-11-16-structural-fidelity-dev-plan.md`、`docs/2026-11-16-test-system-design.md`、`docs/DECISIONS.md`（内容已并入上述两文与本文件历史条目）。
- `README.md` 按套件结构收敛（删状态行/公开 API 索引/设计决策/风险章节；安装 + 五分钟上手实测示例保留）；`README.mbt.md` 精简为指针；`moon.mod` readme 指向 `README.md`，版本 bump 0.1.2 → 0.1.3。
- 引用更新：`tests/ASSETS.md`、`fixtures_test.mbt`、`fixtures_malformed_test.mbt`、`cmd/main/zipmin_wbtest.mbt` 中的文档引用改指 `docs/ARCHITECTURE.md`；`ci.yml` 注释统一「六道门禁」口径。
- **历史映射说明**：本文件旧条目中的「docs/DECISIONS.md」「dev-plan」「test-system-design」分别指已删除文件；其现行内容见 `docs/ARCHITECTURE.md`（D3 → §5；测试分层 → §6；门禁 → §7）。工作包编号 W1–W10 / 验收 ID `T-W*` 保留为历史编号。
- 版本 0.1.3（文档收敛后重新发布，保持发布物 = 快照）。


## 2026-11-30 · 0.1.2：发布记录回填（纯文档）

- **回填 0.1.1 发布记录**：`moon publish` 已完成，`mooncakes.io` 上
  `hnlyxiaobing/dex@0.1.1` 可下载（仓库外临时模块 `moon add hnlyxiaobing/dex` 实测得 0.1.1）；
  发布 commit `01d87b2`，`git tag v0.1.1`；`git ls-remote origin HEAD` = 本地 HEAD；
  GitHub Actions 在 `01d87b2` 上 `ci` 与 `Copilot Setup Steps` 均 success（六道门禁，含 Gate 6/6
  资产门禁 `check-assets: PASSED (6 fixture(s))`）。
- **0.1.0 已弃用**：`moon deprecate` 生效，`moon add --upgrade hnlyxiaobing/dex@0.1.0` 实测给出
  `Warning: Dependency hnlyxiaobing/dex@0.1.0 is deprecated: contains test asset of unverified
  provenance; superseded by 0.1.1`。已下载的 0.1.0 副本无法收回，故在 README §8 与本文件披露。
- **0.1.2 与 0.1.1 的源码 / 测试 / 资产逐字节相同**，仅本 CHANGELOG 与 CI job 名
  （`five-gates` → `six-gates`）变更；因此最新发布物与 HEAD 对齐，不存在「发布落后快照」差额。

## 2026-11-30 · 0.1.1：合规整改（README / 资产 / 许可 / 发布对齐）

> 触发：`docs/项目审查报告.md` 判定 R4（README 四要素）与 R9（来源待核资产已分发）不符合；
> 处置按 `docs/优化开发方案.md` 的 WS-1 … WS-7 执行。**0.1.0 已弃用**：含来源待核的测试样本。

- **WS-1 README（R4）**：`README.md` 新增 §5 安装（`moon add` + 冷检出 CLI 引导）、§6 命令行与示例
  （3 条可直接粘贴的实测命令 + 逐行预期输出 + `0/1/2` 退出码表 + APK 多 dex `--entry` 口径）、
  §7 复验与门禁；`<apk|dex>` 占位符全部替换为仓库内 fixture 路径；性能数字标注复现条件
  （仓库外样本不可克隆复现 + 仓库内合成门禁）。`README.mbt.md` 去 `nocheck`、改实测 CLI 示例、
  补 `--entry/--json` 与退出码。§3 公开 API 索引与 `pkg.generated.mbti` 55 条 `pub` 行集合一致（未改）。
- **WS-2 资产（R9，B 支）**：新增受控自建样本 `tests/src/FxAnno.java` + `tests/build-anno.ps1`
  → `tests/fixtures/fx-anno.classes.dex`（2848 B，javac 21.0.9 `--release 11 -parameters` +
  d8 8.6.2-dev `--min-api 21`）。**全量移除 `tvshell-debug.classes.dex` 的 5 种形态**：
  ① `tests/fixtures/tvshell-debug.classes.dex`（git rm）；② `fixtures_test.mbt` 内嵌副本；
  ③ `dex_sem_annotations_test.mbt` 内嵌副本；④ 两份 tvshell 黄金常量（dexparse + xref）；
  ⑤ 11 个依赖测试改基 `fx-anno`（3 个黄金/冒烟 + 1 个注解 + 1 个静态初值 + 6 个畸形派生）。
  等价覆盖点：EnclosingMethod `VALUE_METHOD`、InnerClass `VALUE_NULL`、MethodParameters 名字数组、
  RUNTIME 形参注解、`static_values` 字符串初值；畸形派生偏移按新母本重算（`code_off=848`）。
  `git grep -i tvshell` 只剩 `docs/DECISIONS.md` 的历史句（含替代说明）与本文件的历史条目。
- **WS-3 许可（R9）**：`LICENSE` 版权行 `Copyright [yyyy] [name of copyright owner]` →
  `Copyright 2026 hnlyxiaobing`；新增 `NOTICE`（AOSP Dalvik 规范 CC-BY-4.0 归属、`dexdump`
  作为 oracle 且不再分发、smali/dexlib2/classfile 未移植声明、测试样本均为受控自建）。
  `tests/ASSETS.md` 重写：每个样本标注「可复现 / 不可克隆后复现」，删除「来源待核」表述。
- **WS-5 文档一致性**：`docs/DECISIONS.md` 抬头改为「后续里程碑裁决以 CHANGELOG 为准」，
  D3 追加 tvshell 移除与 `fx-anno` 替代说明（防回归律不变）；CI 注释删除 `bobzhang/zip@0.1.2`
  模板残留；本文件补「追溯条目（2026-11-19 规则生效前）」。
- **WS-6 加固**：`--method` 越界（`>= method_ids_size` 或负值）由「静默空输出 + 退出 0」改为
  `error: --method 越界：<v>（method_ids_size=<n>）` + **退出码 2**（`cmd/main/util.mbt`
  `method_ref_in_range`；新增 `cmd/main/cli_wbtest.mbt` 边界断言）；新增 DEX 039/040/041
  header 版本号接受测试（`dex_test.mbt`，README §1 补支持边界句）；新增 `.gitattributes`
  （`* text=auto eol=lf`、`*.dex binary`）；新增 `tools/check-assets.py` 并接入 CI **Gate 6/6**。
- **WS-7 空测试（R7）**：`xref_ext_test.mbt`「T-W7-3 0xFE/0xFF 不产 site」由「对 4 变体穷尽
  match（无断言、必然成功）」改为三路真断言——合成 0xFF 单指令样本可解析且两种索引均 0 site、
  合成 0xFE 在无 `method_handles` 表时解析层 fail-closed、全量 site 落点指令 opcode 必属
  0xFA–0xFD；并修正「fx-dyn 含 0xFE」的失实注释（fx-dyn 实为 3 条 0xFC，无 0xFE/0xFF）。
  `xref_test.mbt` 的 `xref_bad_opcode_dex` code_item 补第二个 code unit（0xFA–0xFF 均为
  2 code-unit 格式，原样本必然 `BadCodeItem`）。
- **测试计数**：142 → **144**（+1 CLI 边界白盒、+1 DEX 039–041；空测试改为真断言不计增减）；
  3 个 `#skip` 保持原样。五道门禁 + 资产门禁本地全绿。
- **发布**：`moon.mod` `0.1.0` → `0.1.1`；发布 commit `01d87b2`，`git tag v0.1.1` 指向该提交；
  `moon deprecate 0.1.0`（reason "contains test asset of unverified provenance; superseded by
  0.1.1"）后 `moon publish`。发布记录见下方 0.1.2 条目。

## 2026-11-19 · W5：debug_info 状态机展开视图（新增公开 API）

- 新增 `debugview.mbt`：补齐 B8 深度限制——按 DEX 规范 debug_info_item 状态机逐 opcode
  展开行号/局部变量/文件切换事件为 `DebugEvent` 序列。
- **公开 API（纯加法）**：`pub fn debug_info_view(Bytes, Int32) -> DebugInfoView raise DexError`、
  `pub(all) enum DebugEvent{9 变体}`、`pub(all) struct DebugInfoView{line_start, parameter_names, events}`。
  `pkg.generated.mbti` **+15 处（1 fn + 1 enum[9 var] + 1 struct[3 field]），0 删改**。
- 实现要点：状态机严格按 AOSP dex-format 规范——opcode 0x00 END_SEQUENCE / 0x01
  ADVANCE_PC(uleb) / 0x02 ADVANCE_LINE(sleb) / 0x03–0x05 START_LOCAL 族 / 0x06 END_LOCAL
  / 0x07 RESTART_LOCAL / 0x08–0x09 prologue/epilogue / 0x0A SET_FILE / 0x0B 保留→BadDebugInfo /
  0x0C–0xFF special opcode（line_delta=-4+adj%15, addr_delta=adj/15）。
  名字/类型经 string_ids / type_ids 表解析（MUTF-8，内建 StringCache）；uleb128p1 编码
  （prologue param names: value=0→None, value>0→string_ids[value-1]）。
  事件流长度天然上界（每事件至少 1 字节），无死循环风险。
- 错误映射：越界/截断/坏 uleb/sleb/保留 0x0B→BadDebugInfo；索引越界→InvalidIndex。
  与既有长度校验共存——旧 `code.debug_info` raw 字节保持不变（P4/P5 防火墙律）。
- 新增 6 个测试（136 → 142）：T-W5-1 合成 fixture
  事件序列黄金、T-W5-2 NO_INDEX→None + debug_info_off=0 空视图、T-W5-3 未另立（special
  opcode 公式已在黄金中覆盖）、T-W5-4 0x0B BadDebugInfo + 截断 BadDebugInfo、
  T-W5-5 全前缀截断扫描无 panic、T-W5-6 line_start 恒等式 + P5 防火墙 raw debug_info 不变。
- 五门禁全绿。

## 2026-11-19 · W7：xref 扩展索引覆盖 0xFA–0xFD（新增公开 API，选项 A）

- 新增 `xref_ext.mbt`：补齐 B4 调用图盲区——invoke-polymorphic{,/range}（0xFA/0xFB）
  与 invoke-custom{,/range}（0xFC/0xFD）四指令的调用 site。不改 `build_xref` 输出
  （P5 防火墙律），新建独立的 `XrefIndexExt` / `XrefSiteExt` / `XrefKindExt` 类型族。
- **公开 API（纯加法）**：`pub fn build_xref_ext(DexFile) -> XrefIndexExt raise DexError`、
  `pub(all) enum XrefKindExt{4 变体}`、`pub(all) struct XrefSiteExt{method_ref/offset/target_ref/kind}`、
  `pub struct XrefIndexExt` + 三个查询方法 `sites`/`callees`/`callers`。
  `pkg.generated.mbti` **+12 处（1 fn + 1 enum + 2 struct + 3 方法 + 5 字段），0 删改**。
- target_ref 口径：0xFA/0xFB → method_idx（IndexMethod）；0xFC/0xFD → call_site_idx
  （IndexCallSite）。0xFE/0xFF const 族不产 site。
- 排序契约与 `build_xref` 同构（method_ref 升序 × offset 升序）。`callers`/`callees`
  双向查询一致。
- 新增 6 个测试（130 → 136）：T-W7-1 fx-dyn site 黄金 + 排序契约、T-W7-1 target_ref
  域校验、T-W7-2 P5 防火墙（build_xref 输出不变）、T-W7-3 0xFE/0xFF 不产 site、
  T-W7-4 callers/callees 双向一致、DoD 越界抛 InvalidIndex。
- 五门禁全绿（`moon test` 136/136）；3 个既有 `#skip` 保持原样。

## 2026-11-19 · W10：Multi-DEX 归属声明强化（选项 A，零 API）

- 裁决：Multi-DEX 合并属跨文件信息，非 DEX 格式规范（§9 判据界外），选项 A 通过——
  README 非目标节新增明确声明："不实施 Multi-DEX 合并。DexFile 是单 DEX 文件的完整、
  自洽解析单元，索引空间封闭于自身。MultiDexNotMerged 显式拒绝多 dex 拼接/容器输入。
  跨 DEX 编排属下游工具职责，本库仅保证单 DEX 结构事实忠实可依赖。"
- 零公开 API 变更，`pkg.generated.mbti` 无 diff。既有 `MultiDexNotMerged` 触发口径不变；
  T-W10-1 防火墙——`error: multi-dex / container input` 两用例保持绿（130/130 全绿）。

## 2026-11-19 · W9：hiddenapi 文档声明（选项 A，零 API）

- 裁决：hiddenapi 位（access_flags 高 16 位）属 ART 内部约定，非 DEX 格式规范（§9 判据界外），
  选项 A 通过——README 非目标节新增明确声明："本库不解释、不映射、不声明枚举"。
- 零公开 API 变更，`pkg.generated.mbti` 无 diff。既有 `access_flags` 原始输出口径不变。

## 2026-11-19 · W8：catch handler 多类型展开视图（新增公开 API）

- 新增 `catchview.mbt`：补齐 B7 深度限制——encoded_catch_handler_list 全量
  type_addr_pairs 展开。布局（AOSP dex-format）：uleb128 count + 每 handler
  sleb128 类型对数量（size>0 无 catch-all；size<=0 为 |size| 对 + 1 个 catch-all）、
  |size| 个 (uleb type_idx, uleb addr)、size<=0 时末尾 uleb catch_all_addr。
  不改既有 `CodeItem` / `TryItem` 冻结 struct 与 first_type 口径（P4/P5 防火墙律）。
- **公开 API（纯加法）**：`pub(all) struct CatchHandlerView { pairs : Array[(Int32, Int32)];
  catch_all_offset : Int32? }` 与 `pub fn catch_handlers(Bytes, Int32) ->
  Array[CatchHandlerView] raise DexError`。`pkg.generated.mbti` **+2 处（1 fn + 1 struct），
  0 删改**。`list_off` 为 handler list 的字节偏移（uleb 计数起点）。
- 错误映射（复用 BadCodeItem）：越界 / 坏 uleb/sleb → `BadCodeItem(list_off, …)`，
  与 parse 的 catch handler 解析共用同一 helper（`uleb_code` / `sleb_code`）。
- 新增 5 个测试（125 → 130）：T-W8-1 多类型 handler 全量展开黄金、T-W8-2 catch-all
  Some/None 正确、T-W8-3 恒等式 I5（pairs[0].0 == 旧 catch_type_index）、T-W8-4 P5
  防火墙（parse 旧通道输出不变）、DoD 全前缀截断扫描无 panic。
- 五门禁全绿（`moon test` 130/130）；3 个既有 `#skip` 保持原样。

## 2026-11-19 · W4：map_list 结构化视图（新增公开 API）

- 新增 `maplist.mbt`：把 map_list 从原始字节（`parse_dex.map_list`）升级为逐项 `MapItem`
  视图，不改既有 raw API 语义（P4/P5 防火墙律）。map_item 布局 `u16 type_code｜u16 unused｜
  u32 size｜u32 offset`（AOSP dex-format，12 字节/项）。
- **公开 API（纯加法）**：`pub(all) struct MapItem { type_code : Int32; size : Int32;
  offset : Int32 }` 与 `pub fn map_items(Bytes) -> Array[MapItem] raise DexError`。
  `pkg.generated.mbti` **+2 处（1 fn + 1 struct），0 删改**。type_code 保留原始 u16 值
  （0x0000 header … 0x0008 method_handle），不塞入冻结枚举 `TableKind`。
- 错误映射（复用既有 9 变体，文档注明）：输入 < 0x70 字节 / `map_off` 越界 / count 截断 →
  `UnexpectedEof`（与 parse.mbt 既有口径一致）；`unused` 非 0 / size 为负 / offset 越界 →
  `BadTableOffset(MapList, …)`。`map_off = 0` 返回空数组（map_list 可选）。
- 新增 6 个测试（109 → 115）：T-W4-1 黄金逐项一致（含 0x0007/0x0008 type 原样保留）、
  T-W4-4 map_off=0 → 空数组、T-W4-3 三错误路径（map_off 越界 / count 截断 / unused 非 0）、
  DoD 全前缀截断扫描无 panic（该扫描**实测捕获**并修复了短输入读越界 panic）。
- 五门禁全绿（`moon test` 115/115）；3 个既有 `#skip` 保持原样。

## 2026-11-19 · W6：fill-array-data 元素展开视图（新增公开 API）

- 新增 `payloadview.mbt`：补齐 B10 剩余缺口——fill-array-data-payload 数据元素结构化切片。
  布局 `u16 ident(0x0300)｜u16 element_width｜u32 size｜size*width 字节数据`（AOSP dex-format）。
  坐标与 `decode_payload` 同系（`foff = code_off + 16 + u*2`，`u` 为 payload 相对 insns 区
  的 code unit 偏移）。不改 `decode_payload` 既有 operands 渲染口径（norm 黄金不动，P5）。
- **公开 API（纯加法）**：`pub(all) struct ArrayPayloadView { element_width : Int32;
  elements : Array[Bytes] }` 与 `pub fn array_payload_view(Bytes, Int32, Int32) ->
  ArrayPayloadView raise DexError`。`pkg.generated.mbti` **+2 处（1 fn + 1 struct），0 删改**。
- elements 为原始小端字节切片，不做端序转换（A1 寻址忠实）；奇数总字节对齐 pad 字节不产生
  元素（Σ 元素宽 == size*width 恒等式）。
- 错误映射（复用 BadCodeItem）：非 0x0300 ident / size 溢出（同 decode_payload 口径）/
  width=0 且 size>0 / 数据区截断 → `BadCodeItem(code_off, …)`，无 panic。
- 新增 10 个测试（115 → 125）：T-W6-1 width 1/2/4/8 元素切片黄金、T-W6-2 奇数 pad +
  视图长度恒等式、T-W6-3 size 溢出/ident 非 0x0300/width=0/截断四错误路径、DoD 全前缀
  截断扫描无 panic。
- 五门禁全绿（`moon test` 125/125）；3 个既有 `#skip` 保持原样。

## 2026-11-19 · W3：zipmin 条目 CRC-32 校验 + CLI 收集 fail-closed

- `cmd/main/zipmin.mbt`：新增私有 table-driven CRC-32（IEEE 802.3，反射多项式 `0xEDB88320`，
  初值/终值 `0xFFFFFFFF`，`UInt` 运算，模块级 256 项查表，确定性），core 的 crc32 在 internal
  包不可用故自研。读取条目时比对 CRC：中央目录偏移 `+16`、本地头偏移 `+14`。
- 判定语义：CRC 一致 → 正常返回；CRC 不符 / Deflate 解压失败 / 中央目录与本地头 CRC 非零且
  互相矛盾 → 该条目判失败；任一被选中的 dex 条目失败 → **整体 fail-closed**——`zip_dex_entries`
  返回空表（无部分输出）、stderr 明确诊断（如 `error: APK 条目 CRC 校验失败：<name>`），
  走既有 `main` 失败路径（退出码 1）。
- 现有能力不回退：Store(0)/Deflate(8)、aapt2 风格 local extra 1~3 字节裸填充原样跳过；
  ZIP64 继续显式拒绝（csize/usize `0xFFFFFFFF`、EOCD 计数 `0xFFFF`），口径不变。
- **公开 API 0 变化**：`pkg.generated.mbti` / `cmd/main/pkg.generated.mbti` 快照 0 行增删；
  不改 `parse` / `signature_ok`。
- 新增 6 个测试（103 → 109，白色盒 `cmd/main/zipmin_wbtest.mbt`，合成 ZIP 程序化构造，不引入
  二进制 fixture）：CRC-32 已知向量（`123456789`→`0xCBF43926`）、T-W3-1 Store/Deflate 双形态、
  T-W3-2 Deflate 压缩体损坏失败不 panic、T-W3-3 坏一条 dex 整体拒绝无部分输出、
  T-W3-4 local extra 1~3 字节 padding 回归、T-W3-5 ZIP64 标记显式拒绝。
- 五门禁全绿；3 个既有 `#skip` 保持原样。

## 2026-11-19 · W2 加固：SHA-1 字节提取补齐 `& 0xFFU` 掩码

- `sha1.mbt` 中 16 个消息字的字节→`UInt32` 提取，四个通道统一补齐 `& 0xFFU` 掩码，
  与 `parse.mbt` 的 `read_u32u` 模式对齐；确保无符号语义——即便 `Byte::to_int()` 在
  某后端发生符号扩展也不污染高位（当前 wasm/native 均零扩展，行为不变，属防御性加固）。
- 新增回归测试 1 个（102 → 103）：`[0xDE,0xAD,0xBE,0xEF]` 循环消息（每字节 ≥0x80）
  在 4 / 55 / 56 / 72 字节下与 OS 原生 SHA-1 一致，覆盖单字、单块、块边界、多块四条
  路径，锁定最后一字节（无移位、直接 OR）的无符号掩码语义。wasm 与 native 双后端通过。
- 公开 API 与 `pkg.generated.mbti` 快照 0 行增删（纯内部修改）；五门禁全绿。

## 2026-11-19 · W2：SHA-1 signature 校验值化（新增公开 API）

- 新增 `sha1.mbt`：纯 MoonBit SHA-1（RFC 3174，64 字节分块、大端位长，`UInt` 无符号语义，
  wasm/native 一致），仅供格式完整性校验。
- **公开 API（纯加法）**：`pub fn signature_ok(Bytes) -> Bool raise DexError`——计算
  `bytes[32..]` 的 SHA-1 并与 header[12..32) 的 signature 比对；不足 32 字节抛
  `UnexpectedEof(32)`，其余值化返回。`pkg.generated.mbti` **+1 行，0 删改**。
- 防火墙不变式：`signature_ok` 不在 `parse` 路径调用，`parse` 语义与输出逐字节不变
  （T-W2-5 实测）。
- 新增 6 个测试（96 → 102）：真实 fixture 全通过（4 个）、RFC 3174 已知向量
  （空串 / `abc` / 56B 跨块）、signature 单 bit 翻转、body 翻转 + adler32 重算后
  `parse` 成功而签名为 false、`len<32` 错误路径、防火墙恒等式。
- 说明：SHA-1 仅作格式完整性校验，「通过」不等于来源可信（不承担 APK 签名验签）。

## 2026-11-19 · 文档基线建立（W1）与工具链漂移修复

**五门禁基线（本机实测）**：`moon check --deny-warn` / `moon build` / `moon test` /
`moon fmt --check` / `moon info` 后快照 diff 全绿。`moon test`：**96 passed / 0 failed**；
另有 3 个 `#skip` 用例（不计入通过数）。

- 新增 `tests/ASSETS.md`：登记 6 个文件类样本与 1 个内嵌样本的来源、SHA-256、字节数、
  生成命令与 `dexdump` 规范化口径（`encoded_value` 全 18 种）。
- 新增 `docs/DECISIONS.md`：迁移 D3（`class_data_item` 索引分段复位缺陷，2026-11-07）。
- 消除文档漂移：`xref.mbt` / `semval.mbt` / `cmd/main/main.mbt` / `cmd/main/zipmin.mbt` /
  `tools/bench-dex.ps1` / `fixtures_malformed_test.mbt` 的过期能力描述与跨仓库引用；
  `FIXTURE-*` 标记与示例路径统一为仓库内相对路径，`GOLDEN-*` 标记去掉历史模块前缀。
- `README.md` 公开 API 索引补齐 `pub suberror DexError`、`to_repr`、`pub type MethodHandle`、
  `pub trait Disassembler`、`pub struct AnnotationsIndex` / `XrefIndex`，与
  `pkg.generated.mbti` 逐条一致。
- CI 文案修正：Gate 5 的 API 变更提示指向 `docs/CHANGELOG.md`；删除已不存在的
  `pkg.generated.mbti.r1` 表述。
- 工具链漂移修复（不改变行为，公开 API 快照 0 行增删）：`Bytes::new(0)` →
  `Bytes::make(0, b'\x00')`（`parse.mbt` 两处）；`@flate.inflate_exact(max_output=)` →
  `max_output_bytes=`（`cmd/main/zipmin.mbt`）。

## 追溯条目（2026-11-19 规则生效前，补登）

> 2026-11-19 起确立「加法性 API 变更必须与 `pkg.generated.mbti` 快照同提交、并在本文件登记」的
> 簿记规则。此前三个提交引入的公开面未建 CHANGELOG，此处按 `git log` 补登，属事后追溯，
> 不代表当时已登记。

- `1c73c56`（R2-core 语义补全）：`annotations_index` / `class_annotations` / `annotation_set` /
  `annotation_item` / `encoded_array` / `static_values` / `instruction_operands` /
  `instruction_ref_name` / `method_ref_name` / `field_ref_name` / `type_ref_name` /
  `string_ref_name` / `resolve_ref_name` / `method_ref_of`；类型 `Annotation` /
  `AnnotationElement` / `AnnotationSet` / `AnnotationVisibility` / `AnnotationsDirectory` /
  `AnnotationsIndex` / `EncodedAnnotation` / `EncodedValue` / `InsnOperands` / `IndexKind`。
- `3ff073b`（R3 xref）：`build_xref`；类型 `XrefIndex`（`sites` / `sites_in` / `callers` /
  `callees` / `method_sites` / `field_sites`）、`XrefSite`、`XrefKind`（9 变体）。
- `52fc8ef`（R4 DEX 038+）：`method_handles` / `method_handle_name` / `method_handle_ref_name` /
  `call_sites` / `call_site_name` / `call_site_ref_name`；类型 `MethodHandleItem` /
  `MethodHandleKind` / `MethodHandle` / `CallSiteItem`；`EncodedValue` 新增
  `ValueMethodType` / `ValueMethodHandle`（16 → 18 变体，旧语义不变）。
