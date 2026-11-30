# hnlyxiaobing/dex

把 DEX 字节解析成六表结构、指令序列、注解与交叉引用，输出可读清单与 smali 风格反汇编。

## 安装

```bash
moon add hnlyxiaobing/dex
```

安装后以模块名 `hnlyxiaobing/dex` 导入；公开 API 以 `pkg.generated.mbti` 为准。

## 能力概览

- **六表解析**：header / string / type / proto / field / method / class_def，含索引越界与长度校验
- **指令解码**：`code_item` 全 opcode 序列与结构化操作数（含 DEX 038+ 指令组）
- **反汇编**：`disasm` 输出 smali 风格文本
- **注解与静态值**：`annotations_index` / `static_values` / `encoded_array`（`EncodedValue` 18 类型）
- **交叉引用**：`build_xref` 提供九种 kind 的双向索引；`build_xref_ext` 额外覆盖 invoke-polymorphic / invoke-custom 四类引用，旧索引语义冻结
- **完整性校验**：`signature_ok` 校验 DEX header 的 SHA-1 signature（仅格式完整性，非 APK 签名验签）

索引入口包括 `parse` / `disasm` / `build_xref` / `signature_ok` / `annotations_index` 等。

## 命令行（随仓库附带 `cmd/main`）

```bash
git clone https://github.com/hnlyxiaobing/dex
cd dex
moon run cmd/main --target native -- --help
moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view summary
moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view xref
moon run cmd/main --target native -- disasm tests/fixtures/fx-multidex.classes.dex --method 5
```

`dump` 接受 `.apk` 或 `.dex` 路径，选项 `[--view summary|norm|xref] [--entry <name>] [--json]`；
`disasm` 接受 `.apk` 或 `.dex` 路径，选项 `[--method <ref>] [--entry <name>] [--json]`。

**示例输出**（`--view summary`，前 3 行）：

```text
HDR|magic|'dex\n035\0'
HDR|checksum|d7342612
HDR|signature|771f...7cfd
```

**示例输出**（`disasm --method 5`，前 2 行）：

```text
MREF|5|Lfx/multi/FxMain;|onCreate|(Landroid/os/Bundle;)V
.class public Lfx/multi/FxMain;
```

**退出码**：`0` 成功 · `1` 解析或 I/O 错误（含 APK 条目 CRC 校验失败、输入不可识别）·
`2` 用法错误（未知选项、缺少参数、`--method` 越界、对 `.dex` 用 `--entry`）。
APK 输入条目 CRC-32 不符或解压失败时整体拒绝（fail-closed），无部分输出，退出码 1。

完整示例、预期输出与复验步骤见仓库根 `README.md`；样本来源与生成链见 `tests/ASSETS.md`。

## 依赖与许可

零第三方依赖；`preferred_target = "wasm"`；Apache-2.0。第三方参照归属见 `NOTICE`。
