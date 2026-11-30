# dex · DEX 解析与反汇编

把 DEX 字节解析成六表结构、指令序列、注解与交叉引用，输出可读清单与 smali 风格反汇编。纯 MoonBit 实现，零第三方依赖，wasm/native 双目标。模块划分、设计不变量与测试体系见 `docs/ARCHITECTURE.md`；验收逐条自证见 `docs/ACCEPTANCE.md`。

> 文档边界声明：本文件是仓库入口说明（定位 / 安装 / 示例 / 验证 / 发布）的唯一来源；架构与契约见 `docs/ARCHITECTURE.md`，逐条验收自证见 `docs/ACCEPTANCE.md`，变更历史见 `docs/CHANGELOG.md`，样本登记见 `tests/ASSETS.md`。不重复记录上述内容。

## 能做什么

- header / string / type / proto / field / method / class_def 六表解析与索引校验（DEX 035/037/038/039/040/041）+ code_item 指令解码（含 DEX 038+ 指令组）与结构化操作数
- 注解目录四类、静态字段初值（EncodedValue 18 类型）、方法句柄 / 调用点
- build_xref 九种 kind 与 build_xref_ext 四种扩展引用；视图 map_items / debug_info_view / array_payload_view / catch_handlers 与完整性 signature_ok；dex-cli：dump（summary/norm/xref）、disasm、--json、APK 多 dex（--entry）

## 不做什么

- 不做 Java 反编译、CFG 或数据流分析
- 不实施 Multi-DEX 合并：DexFile 是单 DEX 的完整自洽解析单元，索引空间封闭于自身；跨 DEX 编排属下游工具职责
- 不解释 hiddenapi 位（access_flags 高 16 位按原始值输出）；不推断反射 / MethodHandle 运行时目标 / JNI；不做 OAT/VDEX、写回与 APK 签名验签

## 安装

库（MoonBit 包），零第三方依赖，不需要 `moon update`；要求 `moonc >= 1.0.0-rc1`：

```bash
moon add hnlyxiaobing/dex@0.1.4
```

命令行 dex-cli（随仓库附带），`--target native` 需要本机 C 工具链；库本身 wasm 优先，`moon test` 不需要 native 工具链：

```bash
git clone https://github.com/hnlyxiaobing/dex && cd dex
moon run cmd/main --target native -- --help
```

## 五分钟上手（可复现示例）

以下命令均在仓库根目录执行，样例为仓库内 fixture（`tests/fixtures/`），可直接粘贴复现。预期输出：退出码 0，输出逐行一致。

**示例 1 · 摘要清单**

```bash
moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view summary
```

输出（前 12 行）：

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

退出码 0。加 `--json` 输出单行 JSON；`--view norm` 为黄金规范化口径（HDR+STR+CLZ/MTH+OPS）；`--view xref` 输出 XREF 行。

**示例 2 · 反汇编单个方法**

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

退出码 0。`--method` 越界（`>= method_ids_size` 或负值）报 `error: --method 越界：<v>（method_ids_size=<n>）` 并退出 2。

**示例 3 · 畸形输入 fail-closed**

```bash
moon run cmd/main --target native -- dump tests/fixtures/edge-dex-truncated-512.dex --view summary
```

stdout 为空；stderr 为 `error: hnlyxiaobing/dex.DexError.UnexpectedEof`；退出码 1（无部分输出，不 panic）。

**APK 输入**：自动收集 `classes*.dex` 逐条目输出（不合并），每段以 `DEX|<条目名>` 开头；`--entry <name>` 只处理指定条目；任一被选条目 CRC-32 不符或解压失败即整体拒绝，退出码 1。

## 命令行与验证

`dump <apk|dex> [--view summary|norm|xref] [--entry <name>] [--json]`；`disasm <apk|dex> [--method <ref>] [--entry <name>] [--json]`。

| 退出码 | 含义 |
|---|---|
| `0` | 成功 |
| `1` | 解析或 I/O 错误（含 APK 条目 CRC/解压失败整体拒绝） |
| `2` | 用法错误（未知选项、缺参数、`--method` 越界、对 .dex 用 `--entry`） |

本地复验（仓库根，串行；wasm 后端，无需 native 工具链）：

```powershell
moon check --deny-warn; moon build; moon test; moon fmt --check
moon info; git diff --exit-code -- pkg.generated.mbti cmd/main/pkg.generated.mbti
python tools/check-assets.py
```

性能门禁（可选，需 python 与 native release 构建）：`powershell -File tools/bench-dex.ps1`——合成门禁 4000 类 / 6000 串，阈值 summary 5 s / norm 10 s，2026-11-30 本机实测 322 ms / 96 ms。

## 测试与持续集成

- `moon test`：Total tests: 144, passed: 144, failed: 0（2026-11-30 实测）；另有 3 条显式 `#skip` 用例单列，不计入通过。CI（`.github/workflows/ci.yml`）六道门禁 fail-closed：`moon check --deny-warn` → `moon build` → `moon test` → `moon fmt --check` → `moon info` + 快照零 diff → 资产门禁 `python tools/check-assets.py`。

## 发布

发布到 mooncakes.io：`hnlyxiaobing/dex@0.1.4`（0.1.0 已弃用）；发布记录与冻结留痕见 `docs/ACCEPTANCE.md`。

Apache-2.0，见 LICENSE 与 NOTICE。
