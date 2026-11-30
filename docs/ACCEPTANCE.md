# dex · 验收自证清单（ACCEPTANCE）

> 文档边界声明：本文件是十条验收要求（R0–R9）逐条自证、测试口径、工具链留痕与发布/冻结留痕的唯一来源；架构与测试体系见 `docs/ARCHITECTURE.md`，使用者入口见 `README.md`，变更历史见 `docs/CHANGELOG.md`，样本登记见 `tests/ASSETS.md`。所有数字附命令与日期，只引用仓库内路径。

## 1. 逐条验收自证（R0–R9）

| 要求 | 仓库内证据 | 复现方式 | 判定 |
|---|---|---|---|
| R0 审核通过者无需提交表格，持续开发并上传 GitHub | 持续开发与簿记（`docs/CHANGELOG.md`：W1–W10 与 0.1.1/0.1.2 条目）；GitHub Actions 近期全绿 | 浏览 https://github.com/hnlyxiaobing/dex 的 Actions 页与提交历史 | 符合 |
| R1 MoonBit 为主要实现语言，moonc ≥ 1.0.0-rc1 | 源码全 MoonBit（根包与 cmd/main 的 .mbt 文件）；2026-11-30 实测 moonc v1.0.0-rc1+3c0520448 | `moon version --all`（输出见 §4） | 符合 |
| R2 GitHub 仓库公开可访问、提交记录清晰 | 仓库 public（MoonBit 语言）、master 分支，tag v0.1.1 / v0.1.2 | 浏览器访问仓库页；`git log --oneline` | 符合 |
| R3 源码结构清晰、完成立项声明的核心功能 | 模块地图见 `docs/ARCHITECTURE.md` §3；六表解析 / 指令解码 / 反汇编 / 注解 / 静态值 / xref / CLI 均已实现并有测试 | `moon test`；对照 `docs/ARCHITECTURE.md` §3 读源码 | 符合 |
| R4 README 说明项目目标、安装方式、使用方法、示例并保证可复现 | `README.md`：定位 / 安装 / 五分钟上手 3 示例（精确输出 + 退出码）/ 复验命令，示例全部用仓库内 fixture | 按 `README.md`「五分钟上手」执行 3 条命令 | 符合 |
| R5 使用持续集成工具且覆盖检查、构建、测试 | `.github/workflows/ci.yml` 六道门禁（check / build / test / fmt / info+快照 / 资产）；云端近期全绿 | 查看 GitHub Actions 运行记录；本地等价命令见 `docs/ARCHITECTURE.md` §7 | 符合 |
| R6 至少提供一个可运行示例或最小样例 | `README.md` 3 个可复现示例 + 随仓库 CLI（cmd/main） | 按 `README.md`「五分钟上手」执行 | 符合 |
| R7 提供覆盖核心功能路径的完整测试 | 2026-11-30 实测 `moon test` → Total tests: 144, passed: 144, failed: 0；显式 `#skip` 3 条单列（用例名见 `docs/ARCHITECTURE.md` §6）；L0–L5 分层覆盖核心路径 | `moon test` | 符合 |
| R8 发布到 mooncakes.io | mooncakes.io 上 `hnlyxiaobing/dex` 最新 **0.1.4**（0.1.0 已弃用）；发布源提交 `71f8461`、标签 `v0.1.4`、包哈希见 §5（GET 200 与本地打包一致已复核） | `moon add hnlyxiaobing/dex`；发布记录见 §5 | 符合 |
| R9 使用 OSI 认可的开源许可证，参考/移植符合原许可证 | `moon.mod` 的 `license = "Apache-2.0"`；LICENSE（Copyright 2026 hnlyxiaobing）；NOTICE（AOSP Dalvik 规范 CC-BY-4.0 归属、dexdump 仅作 oracle 不再分发、smali / dexlib2 / classfile 未移植声明）；样本全部受控自建（`tests/ASSETS.md`） | 读 LICENSE / NOTICE / `tests/ASSETS.md`；`python tools/check-assets.py` | 符合 |

判定口径：证据必须仓库内可查、复现命令可直接执行；全部判定「符合」；0.1.4 发布字段已于 2026-11-30 回填完毕。引用口径：测试用例用「文件名 + 用例名」，不用行号；计数为 2026-11-30 实测原文。

## 2. 预期使用场景与核心能力兑现

**场景 S1 · APK → DEX 条目 → 三视图端到端**：`dump <apk>` 自动收集 `classes*.dex` 逐条目输出 summary / norm / xref（不合并），`--entry` 可指定条目——zipmin 路径 + CLI 白盒测试覆盖。

**场景 S2 · 单方法反汇编**：`disasm --method <ref>` 输出 MREF 行 + smali 风格方法体，`--json` 机器可读——`README.md` 示例 2 可复现。

**场景 S3 · 畸形输入 fail-closed**：截断 / 坏 magic / 坏 CRC 一律 stderr 诊断 + 退出码 1，无部分输出、不 panic——`README.md` 示例 3 可复现。

**场景 S4 · 大 DEX 性能门禁**：`powershell -File tools/bench-dex.ps1`（合成 4000 类 / 6000 串，阈值 summary 5 s / norm 10 s，2026-11-30 本机实测 322 ms / 96 ms）。

**场景 S5 · 安全拒绝矩阵**：ZIP 魔数直喂 → `MultiDexNotMerged` + 退出码 1；`--entry` 用于 .dex → 退出码 2；CRC 损坏条目 → 整体拒绝 + 退出码 1（CLI 白盒与 zipmin 白盒覆盖）。

**场景 S6 · 双目标等价**：`moon test` 与 `moon test --target native` 同输入同输出（断言 A6）。场景与测试层对应：S1/S2→L4 CLI E2E、S3/S5→L1+L4、S4→本地 bench 门禁、S6→双目标。

核心能力兑现（按 `README.md` 能力列表与 `docs/CHANGELOG.md` W 条目）：

| 能力 | 实现 | 测试 | 复现 |
|---|---|---|---|
| 六表解析与索引校验（adler32 fail-closed） | parse.mbt | dex_test.mbt、fixtures_test.mbt | `moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view summary` |
| 指令解码与反汇编 | instr.mbt、disasm.mbt | dex_sem_operand_test.mbt、fixtures_test.mbt | `moon run cmd/main --target native -- disasm tests/fixtures/fx-multidex.classes.dex --method 5` |
| 注解四类与静态初值（EncodedValue 18 类型） | annot.mbt、semval.mbt | dex_sem_annotations_test.mbt、dex_sem_consts_test.mbt | `moon test` |
| 交叉引用九 kind | xref.mbt | xref_test.mbt、fixtures_test.mbt | `moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view xref` |
| 完整性校验（SHA-1，值化） | sha1.mbt | fixtures_test.mbt、dex_test.mbt（W2 用例族） | `moon test` |
| 畸形输入拒绝（9 变体白名单） | parse.mbt 等 | fixtures_malformed_test.mbt | `moon run cmd/main --target native -- dump tests/fixtures/edge-dex-truncated-512.dex --view summary`（退出码 1） |
| map_list 结构化视图 | maplist.mbt | maplist_test.mbt | `moon test` |
| method_handles / call_sites（DEX 038+） | invoke.mbt | invoke_test.mbt | `moon test` |
| CLI 三视图 / --json / 退出码矩阵 | cmd/main/main.mbt、render.mbt | cmd/main/cli_wbtest.mbt | 按 `README.md` 示例 1–3 |
| 全方法 opcode 序列黄金（norm 口径） | instr.mbt、cmd/main/render.mbt | fixtures_test.mbt | `moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view norm` |
| 双目标等价（wasm / native） | 全库 | 双后端各跑一遍 `moon test` | `moon test` + `moon test --target native` |

加分项（结构纵深视图，均纯加法演进）：

| 能力 | 实现 | 测试 |
|---|---|---|
| `instruction_operands` 结构化操作数 | operand.mbt | dex_sem_operand_test.mbt |
| `debug_info_view` 状态机展开 | debugview.mbt | debugview_test.mbt |
| `array_payload_view` 元素切片 | payloadview.mbt | payloadview_test.mbt |
| `build_xref_ext`（0xFA–0xFD） | xref_ext.mbt | xref_ext_test.mbt |
| `catch_handlers` 多类型 handler | catchview.mbt | catchview_test.mbt |

复现：`moon test` 全量执行以上 *_test.mbt 用例。端到端命令汇总（仓库根，退出码均 0）：

```powershell
moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view summary
moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view norm
moon run cmd/main --target native -- dump tests/fixtures/fx-multidex.classes.dex --view xref
powershell -File tools/bench-dex.ps1
```

## 3. 测试口径

- **常驻回归**：2026-11-30 实测 `moon test` → Total tests: 144, passed: 144, failed: 0（wasm 后端；双目标各跑一遍）。
- **显式 `#skip`（3 条，单列，永不计入通过）**：fixtures_test.mbt「golden dex phone-1.6.0 [SKIPPED: 第三方样本未提取]」（第三方样本不入库红线，断言点由受控样本 fx-anno / fx-multidex 黄金常驻等价覆盖）、fixtures_test.mbt「dex L3 device [SKIPPED: 本轮不执行真机测试]」、fixtures_malformed_test.mbt「dex malformed: 未知 chunk [SKIPPED: DEX 无 chunk 概念]」（占位防误报）。`moon test --include-skipped` 才执行，结果单独报告。
- **外部 oracle**：dexdump 仅开发期做规范化差分（口径见 `tests/ASSETS.md` §2），黄金期望已内嵌测试代码，CI 与通过计数不依赖任何仓库外工具或脚本。
- **计数来源**：144/144 为 2026-11-30 `moon test` 实测原文（Total tests: 144, passed: 144, failed: 0），3 条 `#skip` 另列；L0–L5 各层均有活跃用例，L3/R 依赖外部条件、显式 SKIPPED 单列（分层见 `docs/ARCHITECTURE.md` §6）。
- **计数纪律**：`#skip` 不计入通过；测试过滤串以 `*` 结尾防假绿；bench 有行数下限断言防「输出为空也算快」。
- **fixture 复现口径**：可复现——fx-anno（tests/src/FxAnno.java + tests/build-anno.ps1）、fx-dyn（tests/src/FxDyn.java + tests/build-dyn.ps1）、edge-dex-truncated-512（程序化派生）；不可克隆后复现——fx-multidex×2、motionshell、AnnoSample（哈希登记、生成链未入库，如实披露）。全部受控自建，无第三方二进制；`python tools/check-assets.py` 双向核对。
- **错误簿记**：DexError 9 变体每个都有显式触发用例，新解析路径复用变体时簿记同提交更新（映射见 `docs/ARCHITECTURE.md` §4）。

## 4. 工具链留痕

2026-11-30 本机实测 `moon version --all`：

```text
moon 0.1.20261126 (ccd306a 2026-11-26)
moonc v1.0.0-rc1+3c0520448 (2026-11-26)
moonrun 0.1.20261126
```

CI 工具链策略（`.github/workflows/ci.yml`）：显式安装官方 latest（版本化产物不可下载），打印实际版本供日志追溯，不静默回退；门禁在 wasm 后端执行。云端 CI（GitHub Actions）在 latest 工具链下近期全绿（六道门禁）；版本漂移不硬失败，实际版本打印留痕。

本地门禁实测（2026-11-30）：六门禁串行全部 EXIT 0——`moon check --deny-warn` / `moon build` / `moon test`（Total tests: 144, passed: 144, failed: 0）/ `moon fmt --check` / `moon info` 后两处 `pkg.generated.mbti` 零 diff / `python tools/check-assets.py` → PASSED (6 fixture(s))。复验命令与顺序见 `docs/ARCHITECTURE.md` §7。

## 5. 发布、资产处置与冻结留痕

**发布记录**：

| 版本 | 状态 | 发布源提交 | 标签 | 包哈希 |
|---|---|---|---|---|
| 0.1.4 | **已发布（2026-11-30，文档口径一致性修复后重新发布）** | `71f846170f6d5079f977f3c31ed960d1f2a0766e` | `v0.1.4`（tag 对象 `5e255d37fb19ce8a2bb18113f65928f3b97f9c27`） | 63 文件 / 208,460 B / SHA-256 `4f7a668f57e4b48de8b6d7a5a05114c02c787a0e2fc4cd78b07792d56652caed` |
| 0.1.3 | 已发布，保持可用 | `8397bfeaa0f126bc31b4abc5875c750390d9ec85` | `v0.1.3`（tag 对象 `af525fe44c0ef3d728ebc3e4e160bc067003f10d`） | 63 文件 / 207,453 B / SHA-256 `8647148ebce88303b949a61f7eba1bc5112d30c45eb677bd382470ab2f347c2f` |
| 0.1.2 | 已发布，保持可用 | 见 `docs/CHANGELOG.md` 0.1.2 条目 | v0.1.2 | 以 mooncakes.io 为准 |
| 0.1.1 | 已发布，保持可用 | 见 `docs/CHANGELOG.md` 0.1.1 条目 | v0.1.1 | 以 mooncakes.io 为准 |
| 0.1.0 | 已弃用（含来源待核测试样本） | — | — | — |

0.1.4 相对 0.1.3 的源码 / 测试 / 资产逐字节相同，仅 `moon.mod` / `README.md` 版本号与 `docs/ACCEPTANCE.md` 的旧版残余风险披露变更；`moon test` 144/144 不变。最终 HEAD 为发布后的纯留痕提交，发布物追溯以 `v0.1.4` 为准。

**发布流程（0.1.4）**：`moon.mod` bump 版本 → 六门禁全绿 → 打 tag → `moon publish` → 下载复核（包哈希 / 包内清单）→ 回填上表。

**发布后复核（已实测）**：GET `https://download.mooncakes.io/user/hnlyxiaobing/dex/0.1.4.zip` → HTTP 200，63 文件 / 208,460 B，下载包 SHA-256 与本地 `moon publish` 产物一致；包内含 `docs/ARCHITECTURE.md` / `docs/ACCEPTANCE.md` / `docs/CHANGELOG.md` / `tests/ASSETS.md` / `NOTICE` / `LICENSE` / `README.md`，无已删文档或临时产物；干净临时项目中 `moon add hnlyxiaobing/dex@0.1.4` 解析到 0.1.4，EXIT 0。

**资产处置与残余风险**：

- tvshell-debug.classes.dex 已全量移除（文件 / 内嵌副本 / 黄金常量共 5 种形态），其注解 / 静态初值断言点由受控自建样本 fx-anno.classes.dex 等价替代（`tests/ASSETS.md`）。
- 3 个 fixture 的生成链未入库（fx-multidex×2、motionshell、AnnoSample），哈希已登记但不可克隆后重建——如实披露，不复现不代表通过。
- 0.1.0 已下载副本无法收回（已弃用并注明原因）。2026-11-30 复核：旧版直链 `https://download.mooncakes.io/user/hnlyxiaobing/dex/0.1.0.zip` 仍返回 HTTP 200（215,800 B），包内仍有 `tests/fixtures/tvshell-debug.classes.dex`（4,368 B）；当前 HEAD 中该文件已无实体（旧名仅见于 CHANGELOG / ACCEPTANCE / ASSETS 的处置说明文字），`0.1.3` 发布包清单亦无该文件名。

**冻结留痕**：最终冻结 HEAD 为纯留痕提交（本文件所在提交；发布源始终为标签 `v0.1.4` / commit `71f8461`，不充当发布包内容）；`git rev-parse HEAD` == `git rev-parse origin/master`；`git status --short` 为空；云端 `ci` workflow 全绿（GitHub Actions 页面可核验：Gate 1–6 全部 success）。
