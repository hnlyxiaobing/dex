# dex · DEX 解析与反汇编

> 独立发布单元 ｜ L1 逆向输入 ｜ `preferred_target = wasm` ｜ Apache-2.0
> 状态：`moon test` **144/144** 通过（2026-11-30 本机复验，另有 3 个 `#skip` 用例不计入）；本文件是本仓库**入口**说明文档，裁决记录见 [`docs/DECISIONS.md`](docs/DECISIONS.md)，变更簿记见 [`docs/CHANGELOG.md`](docs/CHANGELOG.md)，测试样本登记见 [`tests/ASSETS.md`](tests/ASSETS.md)。
> 公开 API 以 `pkg.generated.mbti` 为准（由 `moon info` 生成，禁手工编辑）；加法性变更须登记簿记 + 快照审阅 + 快照门禁。

## 1. 定位与边界

把 DEX 字节解析成六表结构、指令序列、注解与交叉引用，输出可读清单与 smali 风格反汇编。

**能力**

- header / string / type / proto / field / method / class_def 六表解析与索引校验
- `code_item` 指令解码（含 DEX 038+ 指令组）、结构化操作数与全方法 opcode 序列
- 注解目录（class / field / method / parameter 四类）、静态字段初值（`EncodedValue` **18 类型**）、方法句柄 / 调用点
- `build_xref` 九种 kind 的调用点与字段访问点索引；`build_xref_ext` 另覆盖 invoke-polymorphic / invoke-custom 及其 range 四种扩展引用
- W2–W8 新增公开能力：`signature_ok`（SHA-1 完整性）、`map_items`（map_list 结构）、`debug_info_view`（debug 状态机）、`array_payload_view`（数组 payload 元素）、`build_xref_ext`（扩展 xref）、`catch_handlers`（多类型 catch）
- `dex-cli dump --view summary|norm|xref` 与 `disasm`（`--method` / `--json` / `--entry`）

**支持边界**

- 接受的 header 版本号：**035 / 037 / 038 / 039 / 040 / 041**（其余抛 `UnsupportedVersion`）。仓库内只有 035 样本，**039–041 特有布局未经样本验证**；版本号接受层面有合成 header 测试（`dex_test.mbt`）。
- **access_flags 以原始 `Int32` 输出**；高 16 位含 ART hiddenapi 内部标记（blocked/greylist/max-target-* 等），这些位**不属于 DEX 格式规范**而是 Android 运行时在构建过程注入的约定——本库不解释、不映射、不声明枚举

**非目标**

- 不做 Java 反编译、CFG、跨 dex 合并或虚分派展开
- 不覆盖反射、MethodHandle 运行时目标、JNI RegisterNatives、动态代理与运行时织入
- 不 import 任何其他工作区模块
- **不实施 Multi-DEX 合并**：`DexFile` 是单 DEX 文件的完整、自洽解析单元，索引空间封闭于自身。`MultiDexNotMerged` 显式拒绝多 dex 拼接/容器输入。跨 DEX 编排（合并、去重、索引重映射）属下游工具职责，本库仅保证单 DEX 结构事实忠实可依赖

## 2. 关键设计决策（本仓库自足记录）

- 以 `Bytes` 为输入契约，自研解析而不移植 `classfile@0.2.0`（legacy 格式，仅作参照）。
- P0 防回归：`class_data_item` 的 `method_idx_diff` 必须在 direct / virtual 分段处复位；该缺陷曾由黄金差分抓出（见 `docs/DECISIONS.md` D3）。
- 性能门禁：开发期 7.26 MB `classes.dex` 的 `summary` 由 >540 s 优化到 1,014 ms，做法是每类缓存六表而非重建。该数字基于**仓库外**第三方样本（不入库），**不可克隆后复现**；可复现的是仓库内合成门禁 `powershell -File tools/bench-dex.ps1`（4000 类 / 6000 串，阈值 summary 5 s / norm 10 s，2026-11-30 本机实测 322 ms / 96 ms）。
- 全方法 opcode 序列差分取代抽样差分，以保持黄金证据链的捕获能力。

## 3. 公开 API 索引（自动抽取 `pkg.generated.mbti` 的 `pub` 声明行；完整字段见快照）

```text
pub fn annotation_item(Bytes, Int32) -> Annotation raise DexError
pub fn annotation_set(Bytes, Int32) -> AnnotationSet raise DexError
pub fn annotations_index(Bytes) -> AnnotationsIndex raise DexError
pub fn array_payload_view(Bytes, Int32, Int32) -> ArrayPayloadView raise DexError
pub fn build_xref(DexFile) -> XrefIndex raise DexError
pub fn build_xref_ext(DexFile) -> XrefIndexExt raise DexError
pub fn call_site_name(DexFile, Int32) -> String raise DexError
pub fn call_site_ref_name(Bytes, Int32) -> String raise DexError
pub fn call_sites(Bytes) -> Array[CallSiteItem] raise DexError
pub fn catch_handlers(Bytes, Int32) -> Array[CatchHandlerView] raise DexError
pub fn class_annotations(Bytes, Int32) -> AnnotationsDirectory? raise DexError
pub fn debug_info_view(Bytes, Int32) -> DebugInfoView raise DexError
pub fn disasm(DexFile, Int32) -> String raise DexError
pub fn encoded_array(Bytes, Int32) -> Array[EncodedValue] raise DexError
pub fn field_ref_name(DexFile, Int32) -> String raise DexError
pub fn instruction_operands(Instruction) -> InsnOperands raise DexError
pub fn instruction_ref_name(DexFile, Instruction) -> String? raise DexError
pub fn map_items(Bytes) -> Array[MapItem] raise DexError
pub fn method_handle_name(DexFile, Int32) -> String raise DexError
pub fn method_handle_ref_name(Bytes, Int32) -> String raise DexError
pub fn method_handles(Bytes) -> Array[MethodHandleItem] raise DexError
pub fn method_ref_name(DexFile, Int32) -> String raise DexError
pub fn method_ref_of(DexFile, MethodDef) -> Int32?
pub fn parse(Bytes) -> DexFile raise DexError
pub fn proto_name(DexFile, Int32) -> String raise DexError
pub fn resolve_ref_name(DexFile, IndexKind, Int32) -> String raise DexError
pub fn signature_ok(Bytes) -> Bool raise DexError
pub fn static_values(Bytes, Int32) -> Array[EncodedValue] raise DexError
pub fn string_ref_name(DexFile, Int32) -> String raise DexError
pub fn type_ref_name(DexFile, Int32) -> String raise DexError
pub(all) struct Annotation {
pub(all) struct AnnotationElement {
pub(all) struct AnnotationSet {
pub(all) enum AnnotationVisibility {
pub(all) struct AnnotationsDirectory {
pub struct AnnotationsIndex {
pub fn AnnotationsIndex::class_annotations(Self, Int32) -> AnnotationsDirectory? raise DexError
pub fn AnnotationsIndex::static_values(Self, Int32) -> Array[EncodedValue] raise DexError
pub(all) struct ArrayPayloadView {
pub(all) struct CallSiteItem {
pub(all) struct CatchHandlerView {
pub(all) struct ClassDef {
pub(all) struct CodeItem {
pub(all) enum DebugEvent {
  AdvancePc(Int32)
  AdvanceLine(Int32)
  StartLocal(Int32, String, String)
  StartLocalExtended(Int32, String, String, String)
  EndLocal(Int32)
  RestartLocal(Int32)
  SetPrologueEnd
  SetEpilogueBegin
  SetFile(String)
  SpecialOpcode(Int32)
}
pub(all) struct DebugInfoView {
  line_start : Int32
  parameter_names : Array[String?]
  events : Array[DebugEvent]
}
pub suberror DexError {
pub fn DexError::to_repr(Self) -> @debug.Repr
pub(all) struct DexFile {
pub fn DexFile::classes(Self) -> Array[ClassDef]
pub fn DexFile::code(Self, Int32) -> CodeItem? raise DexError
pub fn DexFile::methods(Self, Int32) -> Array[MethodDef] raise DexError
pub fn DexFile::strings(Self) -> Array[String]
pub(all) enum DexVersion {
pub trait Disassembler {
pub(all) struct EncodedAnnotation {
pub(all) enum EncodedValue {
pub(all) struct FieldAnnotations {
pub(all) struct FieldDef {
pub(all) enum IndexKind {
pub(all) struct InsnOperands {
pub(all) struct Instruction {
pub(all) struct MapItem {
pub(all) struct MethodAnnotations {
pub(all) struct MethodDef {
pub type MethodHandle = Int32
pub(all) struct MethodHandleItem {
pub fn MethodHandleItem::is_field_ref(Self) -> Bool
pub fn MethodHandleItem::is_method_ref(Self) -> Bool
pub(all) enum MethodHandleKind {
pub(all) struct ParameterAnnotations {
pub(all) struct ProtoId {
pub(all) enum TableKind {
pub fn TableKind::to_repr(Self) -> @debug.Repr
pub(all) struct TryItem {
pub struct XrefIndex {
pub fn XrefIndex::callees(Self, Int32) -> Array[XrefSite] raise DexError
pub fn XrefIndex::callers(Self, Int32) -> Array[XrefSite] raise DexError
pub fn XrefIndex::field_sites(Self, Int32) -> Array[XrefSite] raise DexError
pub fn XrefIndex::method_sites(Self, Int32) -> Array[XrefSite] raise DexError
pub fn XrefIndex::sites(Self) -> Array[XrefSite]
pub fn XrefIndex::sites_in(Self, Int32) -> Array[XrefSite] raise DexError
pub struct XrefIndexExt {
pub fn XrefIndexExt::callees(Self, Int32) -> Array[XrefSiteExt] raise DexError
pub fn XrefIndexExt::callers(Self, Int32) -> Array[XrefSiteExt] raise DexError
pub fn XrefIndexExt::sites(Self) -> Array[XrefSiteExt]
pub(all) enum XrefKind {
  XrefCallVirtual
  XrefCallSuper
  XrefCallDirect
  XrefCallStatic
  XrefCallInterface
  XrefFieldReadStatic
  XrefFieldWriteStatic
  XrefFieldReadInstance
  XrefFieldWriteInstance
}
pub(all) enum XrefKindExt {
  XrefExtInvokePolymorphic
  XrefExtInvokePolymorphicRange
  XrefExtInvokeCustom
  XrefExtInvokeCustomRange
}
pub(all) struct XrefSite {
pub(all) struct XrefSiteExt {
```

## 4. 依赖、平台与许可

零第三方依赖（`cmd/main` 仅依赖 `moonbitlang/core/*`）；`preferred_target = wasm`；**Apache-2.0**。
第三方参照与归属（AOSP Dalvik 规范文档、`dexdump` oracle、smali / dexlib2 仅作行为对照）见仓库根 [`NOTICE`](NOTICE)；测试样本来源与生成链见 [`tests/ASSETS.md`](tests/ASSETS.md)，全部为受控自建产物。

## 5. 安装

**库（MoonBit 包）**——在任意 MoonBit 模块根目录执行：

```bash
moon add hnlyxiaobing/dex
```

安装后以模块名 `hnlyxiaobing/dex` 导入，包别名按 `moon.pkg` 的 `import` 声明（本仓库内部写作 `@dex`）。

**命令行 `dex-cli`**（随仓库附带 `cmd/main` 可执行包）：

```bash
git clone https://github.com/hnlyxiaobing/dex
cd dex
moon run cmd/main --target native -- --help
```

`--target native` 需要本机 C 工具链（Windows 下为 MSVC / MinGW）；`preferred_target = wasm`，库本身在 wasm 后端构建与测试，`moon test` 不需要 native 工具链。

## 6. 命令行与示例

以下命令均在**仓库根目录**执行，样例为仓库自带的受控自建 fixture（`tests/fixtures/`，来源与 SHA-256 见 `tests/ASSETS.md`），可直接复制粘贴复现。

**示例 1 · 摘要清单（`--view summary`）**

```bash
moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view summary
```

输出（前 12 行，逐行一致）：

```text
HDR|magic|'dex\n035\0'
HDR|checksum|d7342612
HDR|signature|771f...7cfd
HDR|file_size|2116
HDR|header_size|112
HDR|string_ids_size|43
HDR|type_ids_size|12
HDR|proto_ids_size|9
HDR|field_ids_size|3
HDR|method_ids_size|22
HDR|class_defs_size|4
CLZ|Lfx/multi/FxIface;
```

退出码 **0**。同一命令加 `--json` 输出单行 JSON（首字符 `{"tool":"dex-cli",`）；`--view norm` 输出黄金规范化口径（`HDR`+`STR`+`CLZ`/`MTH`+`OPS`），`--view xref` 输出 `XREF|<caller>|<offset>|<kind>|<target>`。

**示例 2 · 反汇编单个方法（`disasm --method`）**

```bash
moon run cmd/main --target native -- disasm tests/fixtures/fx-multidex.classes.dex --method 5
```

输出（完整）：

```text
MREF|5|Lfx/multi/FxMain;|onCreate|(Landroid/os/Bundle;)V
.class public Lfx/multi/FxMain;
.method protected onCreate(Landroid/os/Bundle;)V
    .registers 3
    invoke-super {v1, v2}, Landroid/app/Activity;->onCreate(Landroid/os/Bundle;)V
    new-instance v2, Lfx/multi/FxMultiA;
    const/4 v0, #+0x7
    invoke-direct {v2, v0}, Lfx/multi/FxMultiA;-><init>(I)V
    const/4 v0, #+0x2
    invoke-virtual {v2, v0}, Lfx/multi/FxMultiA;->bump(I)V
    return-void
.end method
```

退出码 **0**。`--method` 取 `method_ids` 的索引（本样本 `method_ids_size=22`）；**越界**（`>= 22` 或负值）报 `error: --method 越界：<v>（method_ids_size=<n>）` 并退出 **2**；索引合法但该方法无 `code_item` 时输出空并退出 0。

**示例 3 · 畸形输入 fail-closed**

```bash
moon run cmd/main --target native -- dump tests/fixtures/edge-dex-truncated-512.dex --view summary
```

stdout 为空；stderr 为 `error: hnlyxiaobing/dex.DexError.UnexpectedEof`；退出码 **1**（无部分输出，不 panic）。

**APK 输入与多 dex**

输入 `.apk` 时自动收集 `classes*.dex`，每段以 `DEX|<条目名>` 开头逐条目输出（**不合并**）；`--entry <name>` 只处理指定条目，条目不存在时报错并退出 1；对 `.dex` 输入使用 `--entry` 属用法错误（退出码 2）。APK 条目 CRC-32 不符或解压失败时**整体拒绝**，无部分输出，退出码 1。

```bash
moon run cmd/main --target native -- dump app.apk --view summary
moon run cmd/main --target native -- dump app.apk --entry classes2.dex --view summary
```

**退出码**

| 码 | 含义 |
|---|---|
| `0` | 成功 |
| `1` | 解析或 I/O 错误（含 APK 条目校验失败、输入不可识别） |
| `2` | 用法错误（未知选项、缺少参数、`--method` 越界、对 `.dex` 用 `--entry`） |

**性能复现**

```bash
powershell -File tools/bench-dex.ps1
```

合成门禁（4000 类 / 6000 串，阈值 summary 5 s / norm 10 s），输出 `PASSED`；§2 的「7.26 MB → 1,014 ms」基于开发期仓库外第三方样本，不入库、不可克隆后复现。

## 7. 复验与门禁

- 冷检出复验（wasm，无需 native 工具链）：`moon clean` → `moon check --deny-warn` → `moon build` → `moon test` → `moon fmt --check` → `moon info` 后检查两处 `pkg.generated.mbti` 无意外 diff。
- 资产门禁：`python tools/check-assets.py`（每个 `tests/fixtures/*` 必须有 `tests/ASSETS.md` 登记行、SHA-256 一致、来源不含「待核」）。
- CI（`.github/workflows/ci.yml`）按上述顺序 fail-closed 执行六道门禁；native CLI 与性能脚本不入 CI（共享机型时间阈值会抖动）。
- 本仓库为独立 Git 仓库，文档与 CI 均自包含，不依赖工作区其他目录。

## 8. 风险与未决

- xref 盲区：反射、运行时目标解析、JNI RegisterNatives、跨 dex 合并、注解/encoded_array 引用。
- 资源表与 DEX 的关联由组合根完成，本库不感知 APK 容器。
- 历史披露：`mooncakes.io` 上的 **0.1.1 是首个合规发布**，**0.1.2 为当前版本**（与 0.1.1 内容逐字节相同，仅回填发布记录）；`0.1.0` 因包含来源待核的测试样本已弃用（见 `docs/CHANGELOG.md`）。已下载的 0.1.0 副本无法收回。
