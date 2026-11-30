// 注解语义测试（语义补全批次新增文件）。
//
// 覆盖：annotation_directory_item（class/field/method/parameter 四类）、
// annotation_set_item、annotation_item、encoded_annotation 与 encoded_value
// 全 18 类型解码（含数组/枚举/嵌套注解/NULL/FIELD/METHOD 与最小宽度编码）。
//
// 受控样本佐证（dexdump -d -a 逐值核对，dexdump 为 Android build-tools 35.0.0）：
//   1) AnnoSample.dex —— 自建：AnnoSample.java 经 javac 21 + d8 生成（受控，非第三方，
//      见 tests/ASSETS.md）；
//   2) fx-anno classes.dex —— 受控自建：tests/src/FxAnno.java 经 tests/build-anno.ps1
//      （javac 21.0.9 + d8 8.6.2-dev）构建（来源与 SHA-256 见 tests/ASSETS.md）。
// 程序化 fixture 仅用于 d8 不会生成的 VALUE_FIELD/VALUE_METHOD/窄宽/错误路径覆盖，
// 不冒充真实格式兼容性；真实语义一律以真实样本佐证。
//
// 本文件的 sem_ 系列辅助与 fixture 供 dex_sem_consts_test.mbt / dex_sem_operand_test.mbt
// 共用（MoonBit 黑盒测试文件共享同一命名空间，前缀避开既有 check/b_/fx_ 前缀）。

///|
/// assert_true 包装：msg 为可选标签参数。
fn sem_check(cond : Bool, msg? : StringView) -> Unit raise {
  match msg {
    Some(m) => assert_true(cond, msg=m)
    None => assert_true(cond)
  }
}

///|
/// assert_eq 包装：msg 为可选标签参数。
fn[T : Eq + Debug] sem_check_eq(a : T, b : T, msg? : String) -> Unit raise {
  match msg {
    Some(m) => assert_eq(a, b, msg=m)
    None => assert_eq(a, b)
  }
}

///|
/// 测试用字节流构造：小端写入。
fn sem_b_u8(arr : Array[Byte], v : Int32) -> Unit {
  arr.push((v & 0xff).to_byte())
}

///|
fn sem_b_u16(arr : Array[Byte], v : Int32) -> Unit {
  sem_b_u8(arr, v & 0xff)
  sem_b_u8(arr, (v >> 8) & 0xff)
}

///|
fn sem_b_u32(arr : Array[Byte], v : Int32) -> Unit {
  sem_b_u16(arr, v & 0xffff)
  sem_b_u16(arr, (v >> 16) & 0xffff)
}

///|
fn sem_b_uleb(arr : Array[Byte], value : Int32) -> Unit {
  let mut v = value
  let mut more = true
  while more {
    let mut b = v & 0x7f
    v = v >> 7
    if v != 0 {
      b = b | 0x80
    } else {
      more = false
    }
    sem_b_u8(arr, b)
  }
}

///|
fn sem_b_patch_u32(arr : Array[Byte], off : Int32, v : Int32) -> Unit {
  arr[off] = (v & 0xff).to_byte()
  arr[off + 1] = ((v >> 8) & 0xff).to_byte()
  arr[off + 2] = ((v >> 16) & 0xff).to_byte()
  arr[off + 3] = ((v >> 24) & 0xff).to_byte()
}

///|
fn sem_b_align4(arr : Array[Byte]) -> Unit {
  while arr.length() % 4 != 0 {
    sem_b_u8(arr, 0)
  }
}

///|
/// 测试侧 adler32（与解析器实现独立，交叉验证）。
fn sem_b_adler(arr : Array[Byte], start : Int32, end : Int32) -> Int32 {
  let mut a = 1
  let mut b = 0
  let mut i = start
  while i < end {
    a = a + arr[i].to_int()
    if a >= 65521 {
      a = a - 65521
    }
    b = b + a
    if b >= 65521 {
      b = b - 65521
    }
    i = i + 1
  }
  (b << 16) | a
}

///|
fn sem_b_fix_checksum(arr : Array[Byte]) -> Unit {
  sem_b_patch_u32(arr, 0x08, sem_b_adler(arr, 12, arr.length()))
}

///|
/// string_data_item：uleb128(utf16_size) + MUTF-8 + 0x00。
fn sem_b_str_item(arr : Array[Byte], s : String) -> Unit {
  sem_b_uleb(arr, s.length())
  for c in s.to_array() {
    let v = c.to_int()
    if v == 0 {
      sem_b_u8(arr, 0xc0)
      sem_b_u8(arr, 0x80)
    } else if v < 0x80 {
      sem_b_u8(arr, v)
    } else if v < 0x800 {
      sem_b_u8(arr, 0xc0 | (v >> 6))
      sem_b_u8(arr, 0x80 | (v & 0x3f))
    } else {
      sem_b_u8(arr, 0xe0 | (v >> 12))
      sem_b_u8(arr, 0x80 | ((v >> 6) & 0x3f))
      sem_b_u8(arr, 0x80 | (v & 0x3f))
    }
  }
  sem_b_u8(arr, 0)
}

///|
/// encoded_value 元素：uleb(name_idx) + format/payload 字节序列。
fn sem_val_bytes(
  arr : Array[Byte],
  name_idx : Int32,
  bytes : Array[Int32],
) -> Unit {
  sem_b_uleb(arr, name_idx)
  for b in bytes {
    sem_b_u8(arr, b)
  }
}

///|
/// 程序化 fixture 的关键偏移（错误路径补丁与 encoded_array 入口用）。
struct SemFixture {
  arr : Array[Byte]
  ann_a1_off : Int32
  ann_a1_e1_off : Int32
  ann_s1_off : Int32
  sv_off : Int32
}

///|
/// 程序化 fixture：含四类注解目录（VALUE_FIELD/METHOD/ENUM/NULL/嵌套/数组/
/// 窄宽/左对齐浮点全覆盖）、static_values 前缀省略语义与全格式指令流的单 DEX。
/// 字符串 37 / 类型 6 / 原型 2 / 字段 4 / 方法 3 / 类 2。
fn sem_build_dex() -> SemFixture {
  let strings = [
    "LTest;", "Ljava/lang/Object;", "V", "I", "LAnno;", "LKind;", "value", "kind",
    "f", "fld", "m", "n", "m2", "VAL", "bar", "foo", "Source.java", "a", "b", "e0",
    "e1", "e2", "e3", "e4", "e5", "e6", "e7", "e8", "e9", "e10", "e11", "e12", "e13",
    "e14", "e15", "x", "VI",
  ]
  let arr : Array[Byte] = []
  for _ in 0..<0x70 {
    sem_b_u8(arr, 0)
  }
  // magic "dex\n035\0"
  sem_b_patch_u32(arr, 0x00, 0x0a786564)
  sem_b_patch_u32(arr, 0x04, 0x00353330)
  for i in 0..<20 {
    arr[0x0C + i] = (0x22).to_byte()
  }
  sem_b_patch_u32(arr, 0x24, 0x70) // header_size
  sem_b_patch_u32(arr, 0x28, 0x12345678) // endian_tag
  // 六表：37 string / 6 type / 2 proto / 4 field / 3 method / 2 class
  sem_b_patch_u32(arr, 0x38, 37)
  sem_b_patch_u32(arr, 0x3C, 0x70)
  let type_ids_off = 0x70 + 37 * 4
  sem_b_patch_u32(arr, 0x40, 6)
  sem_b_patch_u32(arr, 0x44, type_ids_off)
  let proto_ids_off = type_ids_off + 6 * 4
  sem_b_patch_u32(arr, 0x48, 2)
  sem_b_patch_u32(arr, 0x4C, proto_ids_off)
  let field_ids_off = proto_ids_off + 2 * 12
  sem_b_patch_u32(arr, 0x50, 4)
  sem_b_patch_u32(arr, 0x54, field_ids_off)
  let method_ids_off = field_ids_off + 4 * 8
  sem_b_patch_u32(arr, 0x58, 3)
  sem_b_patch_u32(arr, 0x5C, method_ids_off)
  let class_defs_off = method_ids_off + 3 * 8
  sem_b_patch_u32(arr, 0x60, 2)
  sem_b_patch_u32(arr, 0x64, class_defs_off)
  // string_ids 占位（稍后补丁）
  for _ in 0..<37 {
    sem_b_u32(arr, 0)
  }
  // type_ids：类型 0..5 → 字符串 0..5
  for i in 0..<6 {
    sem_b_u32(arr, i)
  }
  // proto_ids：0=()V；1=(I)V
  sem_b_u32(arr, 2) // shorty "V"
  sem_b_u32(arr, 2) // return V
  sem_b_u32(arr, 0)
  sem_b_u32(arr, 36) // shorty "VI"
  sem_b_u32(arr, 2) // return V
  sem_b_u32(arr, 0) // parameters_off 稍后补丁
  // field_ids：0=LTest;->fld:I 1=LKind;->VAL:LKind; 2=LTest;->a:I 3=LTest;->b:I
  sem_b_u16(arr, 0)
  sem_b_u16(arr, 3)
  sem_b_u32(arr, 9)
  sem_b_u16(arr, 5)
  sem_b_u16(arr, 5)
  sem_b_u32(arr, 13)
  sem_b_u16(arr, 0)
  sem_b_u16(arr, 3)
  sem_b_u32(arr, 17)
  sem_b_u16(arr, 0)
  sem_b_u16(arr, 3)
  sem_b_u32(arr, 18)
  // method_ids：0=LTest;->m()V 1=LTest;->n(I)V 2=LAnno;->m2()V
  sem_b_u16(arr, 0)
  sem_b_u16(arr, 0)
  sem_b_u32(arr, 10)
  sem_b_u16(arr, 0)
  sem_b_u16(arr, 1)
  sem_b_u32(arr, 11)
  sem_b_u16(arr, 4)
  sem_b_u16(arr, 0)
  sem_b_u32(arr, 12)
  // class_defs：0=LTest;（带注解/静态初值/代码） 1=LAnno;（空）
  sem_b_u32(arr, 0) // class_idx
  sem_b_u32(arr, 1) // public
  sem_b_u32(arr, 1) // superclass
  sem_b_u32(arr, 0) // interfaces_off
  sem_b_u32(arr, 16) // source_file_idx
  sem_b_u32(arr, 0) // annotations_off 稍后补丁
  sem_b_u32(arr, 0) // class_data_off 稍后补丁
  sem_b_u32(arr, 0) // static_values_off 稍后补丁
  sem_b_u32(arr, 4) // class_idx LAnno;
  sem_b_u32(arr, 1)
  sem_b_u32(arr, 1)
  sem_b_u32(arr, 0)
  sem_b_u32(arr, -1) // source_file_idx = NONE
  sem_b_u32(arr, 0)
  sem_b_u32(arr, 0)
  sem_b_u32(arr, 0)
  // type_list（proto1 参数 I）
  let tl_params_off = arr.length()
  sem_b_u32(arr, 1)
  sem_b_u16(arr, 3)
  sem_b_u16(arr, 0)
  sem_b_patch_u32(arr, proto_ids_off + 20, tl_params_off)
  // string data
  for i in 0..<37 {
    let s_off = arr.length()
    sem_b_patch_u32(arr, 0x70 + i * 4, s_off)
    sem_b_str_item(arr, strings[i])
  }
  sem_b_align4(arr)
  // code_item m（全格式指令流 + packed-switch-payload）
  let code_m_off = arr.length()
  sem_b_u16(arr, 9) // registers_size
  sem_b_u16(arr, 0) // ins_size
  sem_b_u16(arr, 3) // outs_size
  sem_b_u16(arr, 0) // tries_size
  sem_b_u32(arr, 0) // debug_info_off
  sem_b_u32(arr, 42) // insns_size
  let words = [
    0x1012, 0x0113, 0xfffe, 0x0215, 0x4060, 0x0319, 0x0001, 0x0418, 0x0708, 0x0506,
    0x0304, 0x0102, 0x65d0, 0x0007, 0x07d8, 0xff08, 0x0228, 0x2132, 0x0005, 0x0038,
    0x0003, 0x0377, 0x0000, 0x0002, 0x206e, 0x0001, 0x0065, 0x001a, 0x000e, 0x001c,
    0x0005, 0x1052, 0x0000, 0x0060, 0x0002, 0x000e, 0x0100, 0x0001, 0x0000, 0x0000,
    0x0002, 0x0000,
  ]
  for w in words {
    sem_b_u16(arr, w)
  }
  // code_item n（参数方法）
  let code_n_off = arr.length()
  sem_b_u16(arr, 1) // registers_size
  sem_b_u16(arr, 1) // ins_size
  sem_b_u16(arr, 0)
  sem_b_u16(arr, 0)
  sem_b_u32(arr, 0)
  sem_b_u32(arr, 2)
  sem_b_u16(arr, 0x0012) // const/4 v0, #+0x0
  sem_b_u16(arr, 0x000e) // return-void
  sem_b_align4(arr)
  // 注解条目 A1：LAnno; RUNTIME，16 元素（encoded_value 全类型）
  let ann_a1_off = arr.length()
  sem_b_u8(arr, 1) // VISIBILITY_RUNTIME
  sem_b_uleb(arr, 4) // type LAnno;
  sem_b_uleb(arr, 16) // 元素数
  sem_val_bytes(arr, 19, [0x00, 0xff]) // e0 byte -1
  sem_b_uleb(arr, 20)
  let ann_a1_e1_off = arr.length()
  sem_b_u8(arr, 0x02) // e1 short -2（1 字节最小宽度）
  sem_b_u8(arr, 0xfe)
  sem_val_bytes(arr, 21, [0x03, 0xff]) // e2 char 255（零扩展）
  sem_val_bytes(arr, 22, [0x44, 0xc0, 0x1d, 0xfe]) // e3 int -123456（3 字节）
  sem_val_bytes(arr, 23, [0x06, 0xfe]) // e4 long -2（1 字节最小宽度）
  sem_val_bytes(arr, 24, [0x30, 0x60, 0x40]) // e5 float 3.5（左对齐 2 字节）
  sem_val_bytes(arr, 25, [0x31, 0x02, 0xc0]) // e6 double -2.25（左对齐 2 字节）
  sem_val_bytes(arr, 26, [0x17, 0x0e]) // e7 string "bar"
  sem_val_bytes(arr, 27, [0x18, 0x05]) // e8 type LKind;
  sem_val_bytes(arr, 28, [0x19, 0x00]) // e9 field LTest;->fld:I
  sem_val_bytes(arr, 29, [0x1a, 0x02]) // e10 method LAnno;->m2()V
  sem_val_bytes(arr, 30, [0x1b, 0x01]) // e11 enum LKind;->VAL:LKind;
  sem_val_bytes(arr, 31, [0x1c, 0x03, 0x04, 0x01, 0x1e, 0x3f]) // e12 array{1,null,true}
  sem_val_bytes(arr, 32, [0x1d, 0x04, 0x01, 0x06, 0x17, 0x23]) // e13 嵌套注解
  sem_val_bytes(arr, 33, [0x1e]) // e14 null
  sem_val_bytes(arr, 34, [0x1f]) // e15 boolean false
  // A2：LAnno; BUILD，1 元素 e0=string "foo"
  let ann_a2_off = arr.length()
  sem_b_u8(arr, 0)
  sem_b_uleb(arr, 4)
  sem_b_uleb(arr, 1)
  sem_val_bytes(arr, 19, [0x17, 0x0f])
  // A3：LAnno; SYSTEM，1 元素 e0=int -1
  let ann_a3_off = arr.length()
  sem_b_u8(arr, 2)
  sem_b_uleb(arr, 4)
  sem_b_uleb(arr, 1)
  sem_val_bytes(arr, 19, [0x04, 0xff])
  // A4：LAnno; RUNTIME，1 元素 e0=boolean false
  let ann_a4_off = arr.length()
  sem_b_u8(arr, 1)
  sem_b_uleb(arr, 4)
  sem_b_uleb(arr, 1)
  sem_val_bytes(arr, 19, [0x1f])
  // A5：LAnno; RUNTIME，1 元素 e0=short -2
  let ann_a5_off = arr.length()
  sem_b_u8(arr, 1)
  sem_b_uleb(arr, 4)
  sem_b_uleb(arr, 1)
  sem_val_bytes(arr, 19, [0x02, 0xfe])
  // annotation_set_item × 4 + annotation_set_ref_list
  let ann_s1_off = arr.length()
  sem_b_u32(arr, 1)
  sem_b_u32(arr, ann_a1_off)
  let ann_s2_off = arr.length()
  sem_b_u32(arr, 1)
  sem_b_u32(arr, ann_a2_off)
  let ann_s3_off = arr.length()
  sem_b_u32(arr, 2)
  sem_b_u32(arr, ann_a3_off)
  sem_b_u32(arr, ann_a4_off)
  let ann_s4_off = arr.length()
  sem_b_u32(arr, 1)
  sem_b_u32(arr, ann_a5_off)
  let ann_r1_off = arr.length()
  sem_b_u32(arr, 2) // 两个参数：第二个偏移 0 → 空集
  sem_b_u32(arr, ann_s4_off)
  sem_b_u32(arr, 0)
  // annotation_directory_item：class/field/method/parameter 各 1
  let ann_dir_off = arr.length()
  sem_b_u32(arr, ann_s1_off) // class_annotations_off
  sem_b_u32(arr, 1) // fields_size
  sem_b_u32(arr, 1) // methods_size
  sem_b_u32(arr, 1) // params_size
  sem_b_u32(arr, 2) // field_idx a
  sem_b_u32(arr, ann_s2_off)
  sem_b_u32(arr, 0) // method_idx m
  sem_b_u32(arr, ann_s3_off)
  sem_b_u32(arr, 1) // method_idx n
  sem_b_u32(arr, ann_r1_off)
  // class_data：static=[a,b] instance=[fld] direct=[m] virtual=[n]
  let class_data_off = arr.length()
  sem_b_uleb(arr, 2) // static_fields_size
  sem_b_uleb(arr, 1) // instance_fields_size
  sem_b_uleb(arr, 1) // direct_methods_size
  sem_b_uleb(arr, 1) // virtual_methods_size
  sem_b_uleb(arr, 2) // a = field@2
  sem_b_uleb(arr, 8) // static
  sem_b_uleb(arr, 1) // b = field@3
  sem_b_uleb(arr, 8)
  sem_b_uleb(arr, 0) // fld = field@0
  sem_b_uleb(arr, 1)
  sem_b_uleb(arr, 0) // m = method@0
  sem_b_uleb(arr, 1)
  sem_b_uleb(arr, code_m_off)
  sem_b_uleb(arr, 1) // n = method@1
  sem_b_uleb(arr, 1)
  sem_b_uleb(arr, code_n_off)
  // static_values：仅编码前缀 1 个（a=7，b 缺省为 0）
  let static_values_off = arr.length()
  sem_b_uleb(arr, 1)
  sem_b_u8(arr, 0x04) // VALUE_INT
  sem_b_u8(arr, 0x07)
  // 补丁：class_def 三个偏移
  sem_b_patch_u32(arr, class_defs_off + 20, ann_dir_off)
  sem_b_patch_u32(arr, class_defs_off + 24, class_data_off)
  sem_b_patch_u32(arr, class_defs_off + 28, static_values_off)
  // map_list
  sem_b_align4(arr)
  let map_off = arr.length()
  sem_b_u32(arr, 8)
  let map_items = [
    (0x0000, 1, 0x00),
    (0x0001, 37, 0x70),
    (0x0002, 6, type_ids_off),
    (0x0003, 2, proto_ids_off),
    (0x0004, 4, field_ids_off),
    (0x0005, 3, method_ids_off),
    (0x0006, 2, class_defs_off),
    (0x1000, 1, map_off),
  ]
  for item in map_items {
    sem_b_u16(arr, item.0)
    sem_b_u16(arr, 0)
    sem_b_u32(arr, item.1)
    sem_b_u32(arr, item.2)
  }
  sem_b_patch_u32(arr, 0x34, map_off)
  sem_b_patch_u32(arr, 0x20, arr.length())
  sem_b_fix_checksum(arr)
  SemFixture::{
    arr,
    ann_a1_off,
    ann_a1_e1_off,
    ann_s1_off,
    sv_off: static_values_off,
  }
}

///|
/// fixture → Bytes。
fn sem_fixture_bytes(fx : SemFixture) -> Bytes {
  Bytes::from_array(fx.arr)
}

///|
/// L2 真实样本（自建受控）：AnnoSample.java（自建，覆盖注解全类型值与静态初值）
/// 经 javac 21 --release 8 + d8（Android build-tools 35.0.0）生成的 classes.dex
/// （4264 字节，DEX 035）。SHA-256=
/// 16dbf2d6cb0c56a09312af1a1d22ef955fa74c7873a95d326124b4751bc52d0d。
/// 语义基准：dexdump -d -a 输出（注解/静态初值/指令操作数逐值核对）。
fn sem_fixture_anno_dex() -> Bytes {
  b"\x64\x65\x78\x0a\x30\x33\x35\x00\x92\x8e\x4e\xb7\x17\x7a\x30\xa2\xcc\xce\x83\xc4\x7d\x06\x86\xa4\xc2\x4f\x7b\x45\x81\xdb\x6f\x45\xa8\x10\x00\x00\x70\x00\x00\x00\x78\x56\x34\x12\x00\x00\x00\x00\x00\x00\x00\x00\xcc\x0f\x00\x00\x65\x00\x00\x00\x70\x00\x00\x00\x22\x00\x00\x00\x04\x02\x00\x00\x17\x00\x00\x00\x8c\x02\x00\x00\x0f\x00\x00\x00\xa0\x03\x00\x00\x22\x00\x00\x00\x18\x04\x00\x00\x05\x00\x00\x00\x28\x05\x00\x00\xe0\x0a\x00\x00\xc8\x05\x00\x00\xd2\x07\x00\x00\xd4\x07\x00\x00\xdd\x07\x00\x00\xe6\x07\x00\x00\xea\x07\x00\x00\xef\x07\x00\x00\xf4\x07\x00\x00\xfe\x07\x00\x00\x06\x08\x00\x00\x0a\x08\x00\x00\x11\x08\x00\x00\x22\x08\x00\x00\x25\x08\x00\x00\x2b\x08\x00\x00\x2e\x08\x00\x00\x31\x08\x00\x00\x34\x08\x00\x00\x37\x08\x00\x00\x3a\x08\x00\x00\x40\x08\x00\x00\x43\x08\x00\x00\x56\x08\x00\x00\x69\x08\x00\x00\x7b\x08\x00\x00\x90\x08\x00\x00\x9e\x08\x00\x00\xa2\x08\x00\x00\xa7\x08\x00\x00\xce\x08\x00\x00\xf2\x08\x00\x00\x12\x09\x00\x00\x35\x09\x00\x00\x5b\x09\x00\x00\x7a\x09\x00\x00\x96\x09\x00\x00\xad\x09\x00\x00\xc0\x09\x00\x00\xd3\x09\x00\x00\xeb\x09\x00\x00\xfd\x09\x00\x00\x0f\x0a\x00\x00\x23\x0a\x00\x00\x37\x0a\x00\x00\x52\x0a\x00\x00\x75\x0a\x00\x00\x97\x0a\x00\x00\xbf\x0a\x00\x00\xc5\x0a\x00\x00\xce\x0a\x00\x00\xd1\x0a\x00\x00\xd7\x0a\x00\x00\xdb\x0a\x00\x00\xdf\x0a\x00\x00\xe3\x0a\x00\x00\xe7\x0a\x00\x00\xeb\x0a\x00\x00\xef\x0a\x00\x00\xf3\x0a\x00\x00\xf7\x0a\x00\x00\xfb\x0a\x00\x00\x00\x0b\x00\x00\x08\x0b\x00\x00\x0b\x0b\x00\x00\x10\x0b\x00\x00\x14\x0b\x00\x00\x19\x0b\x00\x00\x1c\x0b\x00\x00\x20\x0b\x00\x00\x34\x0b\x00\x00\x49\x0b\x00\x00\x56\x0b\x00\x00\x63\x0b\x00\x00\x6b\x0b\x00\x00\x70\x0b\x00\x00\x73\x0b\x00\x00\x76\x0b\x00\x00\x7d\x0b\x00\x00\x82\x0b\x00\x00\x85\x0b\x00\x00\x8a\x0b\x00\x00\x8d\x0b\x00\x00\x98\x0b\x00\x00\x9e\x0b\x00\x00\xa1\x0b\x00\x00\xa7\x0b\x00\x00\xaa\x0b\x00\x00\xb0\x0b\x00\x00\xbc\x0b\x00\x00\xc2\x0b\x00\x00\xc9\x0b\x00\x00\xd1\x0b\x00\x00\xd7\x0b\x00\x00\xe2\x0b\x00\x00\xe5\x0b\x00\x00\xf4\x0b\x00\x00\xf9\x0b\x00\x00\xfe\x0b\x00\x00\x08\x0c\x00\x00\x0f\x0c\x00\x00\x18\x0c\x00\x00\x20\x0c\x00\x00\x0b\x00\x00\x00\x0d\x00\x00\x00\x0e\x00\x00\x00\x0f\x00\x00\x00\x10\x00\x00\x00\x11\x00\x00\x00\x14\x00\x00\x00\x15\x00\x00\x00\x16\x00\x00\x00\x17\x00\x00\x00\x18\x00\x00\x00\x1b\x00\x00\x00\x1c\x00\x00\x00\x1d\x00\x00\x00\x1e\x00\x00\x00\x1f\x00\x00\x00\x20\x00\x00\x00\x21\x00\x00\x00\x22\x00\x00\x00\x23\x00\x00\x00\x25\x00\x00\x00\x26\x00\x00\x00\x28\x00\x00\x00\x29\x00\x00\x00\x2a\x00\x00\x00\x2b\x00\x00\x00\x2c\x00\x00\x00\x2d\x00\x00\x00\x30\x00\x00\x00\x3d\x00\x00\x00\x41\x00\x00\x00\x42\x00\x00\x00\x43\x00\x00\x00\x44\x00\x00\x00\x0b\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x0d\x00\x00\x00\x01\x00\x00\x00\x00\x00\x00\x00\x0e\x00\x00\x00\x02\x00\x00\x00\x00\x00\x00\x00\x0f\x00\x00\x00\x03\x00\x00\x00\x00\x00\x00\x00\x10\x00\x00\x00\x04\x00\x00\x00\x00\x00\x00\x00\x11\x00\x00\x00\x05\x00\x00\x00\x00\x00\x00\x00\x13\x00\x00\x00\x06\x00\x00\x00\x00\x00\x00\x00\x19\x00\x00\x00\x06\x00\x00\x00\xac\x07\x00\x00\x13\x00\x00\x00\x08\x00\x00\x00\x00\x00\x00\x00\x13\x00\x00\x00\x13\x00\x00\x00\x00\x00\x00\x00\x1a\x00\x00\x00\x15\x00\x00\x00\xb4\x07\x00\x00\x13\x00\x00\x00\x16\x00\x00\x00\x00\x00\x00\x00\x13\x00\x00\x00\x17\x00\x00\x00\x00\x00\x00\x00\x19\x00\x00\x00\x17\x00\x00\x00\xac\x07\x00\x00\x19\x00\x00\x00\x18\x00\x00\x00\xac\x07\x00\x00\x30\x00\x00\x00\x1c\x00\x00\x00\x00\x00\x00\x00\x3d\x00\x00\x00\x1d\x00\x00\x00\x00\x00\x00\x00\x3e\x00\x00\x00\x1d\x00\x00\x00\xbc\x07\x00\x00\x40\x00\x00\x00\x1d\x00\x00\x00\xc4\x07\x00\x00\x3f\x00\x00\x00\x1d\x00\x00\x00\xcc\x07\x00\x00\x41\x00\x00\x00\x1e\x00\x00\x00\x00\x00\x00\x00\x13\x00\x00\x00\x1f\x00\x00\x00\x00\x00\x00\x00\x13\x00\x00\x00\x20\x00\x00\x00\x00\x00\x00\x00\x06\x00\x20\x00\x01\x00\x00\x00\x06\x00\x06\x00\x09\x00\x00\x00\x06\x00\x06\x00\x0c\x00\x00\x00\x09\x00\x04\x00\x50\x00\x00\x00\x0a\x00\x1f\x00\x31\x00\x00\x00\x0a\x00\x00\x00\x32\x00\x00\x00\x0a\x00\x01\x00\x33\x00\x00\x00\x0a\x00\x02\x00\x34\x00\x00\x00\x0a\x00\x03\x00\x35\x00\x00\x00\x0a\x00\x04\x00\x36\x00\x00\x00\x0a\x00\x05\x00\x37\x00\x00\x00\x0a\x00\x1c\x00\x38\x00\x00\x00\x0a\x00\x17\x00\x39\x00\x00\x00\x0a\x00\x1e\x00\x3a\x00\x00\x00\x1b\x00\x1b\x00\x2f\x00\x00\x00\x06\x00\x16\x00\x02\x00\x00\x00\x06\x00\x10\x00\x06\x00\x00\x00\x06\x00\x12\x00\x07\x00\x00\x00\x06\x00\x07\x00\x62\x00\x00\x00\x06\x00\x16\x00\x63\x00\x00\x00\x07\x00\x15\x00\x48\x00\x00\x00\x07\x00\x00\x00\x49\x00\x00\x00\x07\x00\x01\x00\x4a\x00\x00\x00\x07\x00\x09\x00\x4c\x00\x00\x00\x07\x00\x02\x00\x4d\x00\x00\x00\x07\x00\x03\x00\x4f\x00\x00\x00\x07\x00\x14\x00\x51\x00\x00\x00\x07\x00\x04\x00\x52\x00\x00\x00\x07\x00\x06\x00\x53\x00\x00\x00\x07\x00\x05\x00\x54\x00\x00\x00\x07\x00\x0f\x00\x5c\x00\x00\x00\x07\x00\x0c\x00\x5e\x00\x00\x00\x07\x00\x08\x00\x5f\x00\x00\x00\x08\x00\x06\x00\x53\x00\x00\x00\x08\x00\x0c\x00\x61\x00\x00\x00\x09\x00\x10\x00\x07\x00\x00\x00\x09\x00\x11\x00\x56\x00\x00\x00\x0a\x00\x10\x00\x06\x00\x00\x00\x0a\x00\x10\x00\x07\x00\x00\x00\x0a\x00\x0d\x00\x4e\x00\x00\x00\x0a\x00\x13\x00\x55\x00\x00\x00\x12\x00\x10\x00\x07\x00\x00\x00\x15\x00\x12\x00\x07\x00\x00\x00\x15\x00\x0a\x00\x62\x00\x00\x00\x16\x00\x10\x00\x07\x00\x00\x00\x18\x00\x10\x00\x07\x00\x00\x00\x18\x00\x0e\x00\x47\x00\x00\x00\x18\x00\x0c\x00\x60\x00\x00\x00\x20\x00\x0b\x00\x4b\x00\x00\x00\x06\x00\x00\x00\x11\x40\x00\x00\x15\x00\x00\x00\x00\x00\x00\x00\x0a\x00\x00\x00\x4c\x0f\x00\x00\xe1\x0d\x00\x00\x00\x00\x00\x00\x07\x00\x00\x00\x01\x26\x00\x00\x16\x00\x00\x00\xa4\x07\x00\x00\x0a\x00\x00\x00\x6c\x0f\x00\x00\x09\x0e\x00\x00\x00\x00\x00\x00\x08\x00\x00\x00\x01\x26\x00\x00\x16\x00\x00\x00\xa4\x07\x00\x00\x0a\x00\x00\x00\x84\x0f\x00\x00\x41\x0e\x00\x00\x00\x00\x00\x00\x09\x00\x00\x00\x01\x00\x00\x00\x16\x00\x00\x00\x00\x00\x00\x00\x0a\x00\x00\x00\x94\x0f\x00\x00\x4d\x0e\x00\x00\x00\x00\x00\x00\x0a\x00\x00\x00\x01\x00\x00\x00\x16\x00\x00\x00\x00\x00\x00\x00\x0a\x00\x00\x00\xbc\x0f\x00\x00\x5d\x0e\x00\x00\x89\x0e\x00\x00\x02\x00\x01\x00\x02\x00\x00\x00\x76\x07\x00\x00\x09\x00\x00\x00\x1c\x00\x06\x00\x71\x20\x1c\x00\x10\x00\x0c\x01\x1f\x01\x06\x00\x11\x01\x00\x00\x03\x00\x00\x00\x00\x00\x00\x00\x7b\x07\x00\x00\x0e\x00\x00\x00\x12\x20\x23\x00\x20\x00\x62\x01\x01\x00\x12\x02\x4d\x01\x00\x02\x62\x01\x02\x00\x12\x12\x4d\x01\x00\x02\x11\x00\x01\x00\x00\x00\x01\x00\x00\x00\x7b\x07\x00\x00\x09\x00\x00\x00\x62\x00\x00\x00\x6e\x10\x21\x00\x00\x00\x0c\x00\x1f\x00\x20\x00\x11\x00\x00\x00\x03\x00\x00\x00\x03\x00\x00\x00\x7b\x07\x00\x00\x1b\x00\x00\x00\x22\x00\x06\x00\x1a\x01\x09\x00\x12\x02\x70\x30\x02\x00\x10\x02\x69\x00\x01\x00\x22\x00\x06\x00\x1a\x01\x0c\x00\x12\x12\x70\x30\x02\x00\x10\x02\x69\x00\x02\x00\x71\x00\x00\x00\x00\x00\x0c\x00\x69\x00\x00\x00\x0e\x00\x00\x00\x03\x00\x03\x00\x03\x00\x00\x00\x7f\x07\x00\x00\x04\x00\x00\x00\x70\x30\x1b\x00\x10\x02\x0e\x00\x01\x00\x01\x00\x01\x00\x00\x00\x85\x07\x00\x00\x04\x00\x00\x00\x70\x10\x1d\x00\x00\x00\x0e\x00\x03\x00\x03\x00\x01\x00\x00\x00\x89\x07\x00\x00\x06\x00\x00\x00\x22\x01\x12\x00\x70\x10\x1a\x00\x01\x00\x27\x01\x02\x00\x01\x00\x02\x00\x00\x00\x8f\x07\x00\x00\x14\x00\x00\x00\x22\x00\x18\x00\x70\x10\x1e\x00\x00\x00\x6e\x20\x1f\x00\x10\x00\x0c\x01\x1a\x00\x5d\x00\x6e\x20\x1f\x00\x01\x00\x0c\x01\x6e\x10\x20\x00\x01\x00\x0c\x01\x11\x01\x03\x00\x00\x00\x03\x00\x00\x00\x94\x07\x00\x00\x0a\x00\x00\x00\x12\x20\x12\x31\x12\x12\x24\x30\x1f\x00\x02\x01\x0c\x00\x69\x00\x04\x00\x0e\x00\x01\x00\x01\x00\x01\x00\x00\x00\x98\x07\x00\x00\x04\x00\x00\x00\x70\x10\x1d\x00\x00\x00\x0e\x00\x03\x00\x01\x00\x01\x00\x00\x00\x9c\x07\x00\x00\x11\x00\x00\x00\x22\x00\x09\x00\x70\x10\x14\x00\x00\x00\x14\x01\xeb\x32\xa4\xf8\x59\x01\x03\x00\x12\x00\x46\x02\x02\x00\x71\x10\x18\x00\x02\x00\x0e\x00\x09\x01\x00\x0e\x00\x09\x00\x0e\x00\x09\x02\x00\x00\x0e\x00\x28\x00\x0e\x00\x30\x02\x00\x00\x0e\x00\x42\x01\x00\x0e\x00\x3f\x00\x0e\x00\x07\x00\x0e\x00\x46\x01\x00\x0e\x5a\x5a\x69\x00\x01\x00\x00\x00\x19\x00\x00\x00\x01\x00\x00\x00\x17\x00\x00\x00\x02\x00\x00\x00\x13\x00\x17\x00\x02\x00\x00\x00\x04\x00\x17\x00\x02\x00\x00\x00\x17\x00\x04\x00\x01\x00\x00\x00\x21\x00\x00\x00\x07\x24\x56\x41\x4c\x55\x45\x53\x00\x07\x24\x76\x61\x6c\x75\x65\x73\x00\x02\x28\x29\x00\x03\x28\x29\x56\x00\x03\x2a\x3e\x3b\x00\x08\x3c\x63\x6c\x69\x6e\x69\x74\x3e\x00\x06\x3c" +
  b"\x69\x6e\x69\x74\x3e\x00\x02\x3e\x3b\x00\x05\x41\x4c\x50\x48\x41\x00\x0f\x41\x6e\x6e\x6f\x53\x61\x6d\x70\x6c\x65\x2e\x6a\x61\x76\x61\x00\x01\x42\x00\x04\x42\x45\x54\x41\x00\x01\x43\x00\x01\x44\x00\x01\x46\x00\x01\x49\x00\x01\x4a\x00\x04\x4b\x69\x6e\x64\x00\x01\x4c\x00\x11\x4c\x41\x6e\x6e\x6f\x53\x61\x6d\x70\x6c\x65\x24\x4b\x69\x6e\x64\x3b\x00\x11\x4c\x41\x6e\x6e\x6f\x53\x61\x6d\x70\x6c\x65\x24\x4d\x65\x74\x61\x3b\x00\x10\x4c\x41\x6e\x6e\x6f\x53\x61\x6d\x70\x6c\x65\x24\x53\x75\x62\x3b\x00\x13\x4c\x41\x6e\x6e\x6f\x53\x61\x6d\x70\x6c\x65\x24\x54\x61\x72\x67\x65\x74\x3b\x00\x0c\x4c\x41\x6e\x6e\x6f\x53\x61\x6d\x70\x6c\x65\x3b\x00\x02\x4c\x4c\x00\x03\x4c\x4c\x4c\x00\x25\x4c\x64\x61\x6c\x76\x69\x6b\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x41\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x44\x65\x66\x61\x75\x6c\x74\x3b\x00\x22\x4c\x64\x61\x6c\x76\x69\x6b\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x45\x6e\x63\x6c\x6f\x73\x69\x6e\x67\x43\x6c\x61\x73\x73\x3b\x00\x1e\x4c\x64\x61\x6c\x76\x69\x6b\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x49\x6e\x6e\x65\x72\x43\x6c\x61\x73\x73\x3b\x00\x21\x4c\x64\x61\x6c\x76\x69\x6b\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x4d\x65\x6d\x62\x65\x72\x43\x6c\x61\x73\x73\x65\x73\x3b\x00\x24\x4c\x64\x61\x6c\x76\x69\x6b\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x4d\x65\x74\x68\x6f\x64\x50\x61\x72\x61\x6d\x65\x74\x65\x72\x73\x3b\x00\x1d\x4c\x64\x61\x6c\x76\x69\x6b\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x53\x69\x67\x6e\x61\x74\x75\x72\x65\x3b\x00\x1a\x4c\x64\x61\x6c\x76\x69\x6b\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x54\x68\x72\x6f\x77\x73\x3b\x00\x15\x4c\x6a\x61\x76\x61\x2f\x69\x6f\x2f\x49\x4f\x45\x78\x63\x65\x70\x74\x69\x6f\x6e\x3b\x00\x11\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x43\x6c\x61\x73\x73\x3b\x00\x11\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x43\x6c\x61\x73\x73\x3c\x00\x16\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x44\x65\x70\x72\x65\x63\x61\x74\x65\x64\x3b\x00\x10\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x45\x6e\x75\x6d\x3b\x00\x10\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x45\x6e\x75\x6d\x3c\x00\x12\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x4f\x62\x6a\x65\x63\x74\x3b\x00\x12\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x53\x74\x72\x69\x6e\x67\x3b\x00\x19\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x53\x74\x72\x69\x6e\x67\x42\x75\x69\x6c\x64\x65\x72\x3b\x00\x21\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x41\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x3b\x00\x20\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x52\x65\x74\x65\x6e\x74\x69\x6f\x6e\x3b\x00\x26\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x61\x6e\x6e\x6f\x74\x61\x74\x69\x6f\x6e\x2f\x52\x65\x74\x65\x6e\x74\x69\x6f\x6e\x50\x6f\x6c\x69\x63\x79\x3b\x00\x04\x4d\x65\x74\x61\x00\x07\x52\x55\x4e\x54\x49\x4d\x45\x00\x01\x53\x00\x04\x53\x41\x72\x72\x00\x02\x53\x42\x00\x02\x53\x43\x00\x02\x53\x44\x00\x02\x53\x46\x00\x02\x53\x49\x00\x02\x53\x4c\x00\x02\x53\x53\x00\x02\x53\x54\x00\x02\x53\x5a\x00\x03\x53\x75\x62\x00\x06\x54\x61\x72\x67\x65\x74\x00\x01\x56\x00\x03\x56\x49\x4c\x00\x02\x56\x4c\x00\x03\x56\x4c\x49\x00\x01\x5a\x00\x02\x5b\x49\x00\x12\x5b\x4c\x41\x6e\x6e\x6f\x53\x61\x6d\x70\x6c\x65\x24\x4b\x69\x6e\x64\x3b\x00\x13\x5b\x4c\x6a\x61\x76\x61\x2f\x6c\x61\x6e\x67\x2f\x53\x74\x72\x69\x6e\x67\x3b\x00\x0b\x61\x63\x63\x65\x73\x73\x46\x6c\x61\x67\x73\x00\x0b\x61\x6e\x6e\x6f\x2d\x73\x74\x72\x69\x6e\x67\x00\x06\x61\x70\x70\x65\x6e\x64\x00\x03\x61\x72\x72\x00\x01\x62\x00\x01\x63\x00\x05\x63\x6c\x6f\x6e\x65\x00\x03\x63\x6c\x73\x00\x01\x64\x00\x03\x65\x6e\x63\x00\x01\x66\x00\x09\x66\x69\x65\x6c\x64\x41\x6e\x6e\x6f\x00\x04\x66\x6c\x61\x67\x00\x01\x69\x00\x04\x6b\x69\x6e\x64\x00\x01\x6c\x00\x04\x6d\x61\x69\x6e\x00\x0a\x6d\x65\x74\x68\x6f\x64\x41\x6e\x6e\x6f\x00\x04\x6e\x61\x6d\x65\x00\x05\x6e\x61\x6d\x65\x73\x00\x06\x6e\x65\x73\x74\x65\x64\x00\x04\x6e\x6f\x6e\x65\x00\x09\x6f\x6e\x2d\x6d\x65\x74\x68\x6f\x64\x00\x01\x73\x00\x0d\x73\x74\x61\x74\x69\x63\x2d\x73\x74\x72\x69\x6e\x67\x00\x03\x73\x74\x72\x00\x03\x73\x75\x62\x00\x08\x74\x6f\x53\x74\x72\x69\x6e\x67\x00\x05\x76\x61\x6c\x75\x65\x00\x07\x76\x61\x6c\x75\x65\x4f\x66\x00\x06\x76\x61\x6c\x75\x65\x73\x00\x9b\x01\x7e\x7e\x44\x38\x7b\x22\x62\x61\x63\x6b\x65\x6e\x64\x22\x3a\x22\x64\x65\x78\x22\x2c\x22\x63\x6f\x6d\x70\x69\x6c\x61\x74\x69\x6f\x6e\x2d\x6d\x6f\x64\x65\x22\x3a\x22\x64\x65\x62\x75\x67\x22\x2c\x22\x68\x61\x73\x2d\x63\x68\x65\x63\x6b\x73\x75\x6d\x73\x22\x3a\x66\x61\x6c\x73\x65\x2c\x22\x6d\x69\x6e\x2d\x61\x70\x69\x22\x3a\x31\x2c\x22\x73\x68\x61\x2d\x31\x22\x3a\x22\x61\x62\x61\x61\x62\x34\x36\x39\x62\x35\x65\x62\x64\x34\x64\x64\x32\x62\x62\x39\x31\x62\x61\x30\x65\x64\x36\x66\x34\x35\x32\x37\x37\x66\x61\x61\x65\x34\x63\x61\x22\x2c\x22\x76\x65\x72\x73\x69\x6f\x6e\x22\x3a\x22\x38\x2e\x36\x2e\x32\x2d\x64\x65\x76\x22\x7d\x00\x02\x0f\x02\x45\x1c\x01\x44\x00\x80\x00\x58\x1c\x01\x1e\x02\x0f\x02\x45\x1c\x02\x24\x00\x10\x24\x00\x10\x58\x1c\x02\x1e\x1e\x02\x10\x01\x61\x1c\x01\x17\x04\x02\x0c\x01\x61\x18\x0a\x02\x0d\x02\x45\x24\x19\x40\x57\x17\x12\x02\x10\x01\x61\x1c\x03\x17\x27\x17\x14\x17\x08\x02\x10\x01\x61\x1c\x03\x17\x03\x17\x24\x17\x05\x02\x0b\x01\x61\x1d\x07\x0d\x48\x1c\x00\x49\x00\x00\x4a\x03\x00\x4c\x18\x16\x4d\x11\x00\x4f\x10\x00\x51\x1f\x52\x04\x00\x53\x1b\x01\x54\x06\x00\x5c\x02\x00\x5e\x17\x00\x5f\x1d\x08\x01\x61\x17\x5a\x02\x0d\x02\x45\x24\x09\x26\x57\x17\x2e\x01\x1a\x01\x61\x1b\x0e\x02\x0b\x01\x61\x1d\x08\x02\x53\x1b\x01\x61\x17\x00\x02\x0d\x02\x45\x24\x09\x26\x57\x17\x3b\x01\x07\x01\x5e\x17\x5b\x02\x11\x01\x61\x1c\x01\x18\x12\x01\x14\x00\x01\x07\x01\x52\x04\x01\x01\x07\x01\x52\x04\x02\x01\x07\x01\x52\x04\x07\x01\x07\x0d\x48\x1c\x03\x04\x01\x04\xfe\x04\x03\x49\x00\xf8\x4a\x03\x5a\x4c\x18\x17\x4d\x31\x02\xc0\x4f\x30\x60\x40\x51\x3f\x52\x44\xc0\x1d\xfe\x53\x1b\x02\x54\xe6\xef\xcd\xab\x89\x67\x45\x23\x01\x5c\x22\xd4\xfe\x5e\x17\x46\x5f\x1d\x08\x02\x53\x1b\x02\x61\x17\x59\x02\x0d\x02\x45\x04\x09\x57\x17\x3c\x02\x0e\x01\x61\x1c\x04\x18\x09\x18\x07\x18\x08\x18\x06\x03\x00\x05\x00\x00\x9a\x20\x01\x99\x80\x01\x01\x99\x80\x01\x00\x8a\x20\xec\x0b\x01\x88\x80\x04\xbc\x0c\x01\x82\x80\x04\x84\x0d\x01\x09\xc8\x0b\x01\x09\x98\x0c\x00\x00\x00\x0d\x05\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x01\x81\x08\x00\x00\x00\x00\x02\x12\x81\x08\x00\x01\x81\x08\x00\x00\x01\x01\x01\x03\x01\x14\x81\x80\x04\x9c\x0d\x15\x01\xb4\x0d\x0a\x00\x04\x00\x04\x19\x01\x19\x01\x19\x01\x19\x01\x19\x01\x19\x01\x19\x01\x19\x01\x19\x01\x19\x16\x88\x80\x04\x88\x0e\x01\x81\x80\x04\xac\x0e\x01\x09\xd0\x0d\x01\x09\xc4\x0e\x0a\x1e\x00\xf8\x03\x41\x31\x02\xc0\x30\x60\x40\x64\xeb\x32\xa4\xf8\xe6\xef\xcd\xab\x90\x78\x56\x34\x12\x22\x2e\xfb\x17\x5d\x3f\x00\x00\x00\x00\x00\x00\x00\x01\x00\x00\x00\xbe\x0c\x00\x00\x02\x00\x00\x00\xcc\x0c\x00\x00\xdd\x0c\x00\x00\x03\x00\x00\x00\xe5\x0c\x00\x00\xeb\x0c\x00\x00\xf5\x0c\x00\x00\x01\x00\x00\x00\x01\x0d\x00\x00\x04\x00\x00\x00\x0d\x0d\x00\x00\xe5\x0c\x00\x00\x3e\x0d\x00\x00\x48\x0d\x00\x00\x03\x00\x00\x00\x4e\x0d\x00\x00\xe5\x0c\x00\x00\x5b\x0d\x00\x00\x03\x00\x00\x00\x65\x0d\x00\x00\x6b\x0d\x00\x00\x73\x0d\x00\x00\x01\x00\x00\x00\x76\x0d\x00\x00\x01\x00\x00\x00\x7c\x0d\x00\x00\x01\x00\x00\x00\x82\x0d\x00\x00\x03\x00\x00\x00\x88\x0d\x00\x00\xe5\x0c\x00\x00\xca\x0d\x00\x00\x01\x00\x00\x00\xd3\x0d\x00\x00\x02\x00\x00\x00\x10\x0f\x00\x00\x18\x0f\x00\x00\xc4\x0e\x00\x00\x00\x00\x00\x00\x02\x00\x00\x00\x00\x00\x00\x00\x02\x00\x00\x00\xb8\x0e\x00\x00\x03\x00\x00\x00\xb0\x0e\x00\x00\xdc\x0e\x00\x00\x00\x00\x00\x00\x01\x00\x00\x00\x00\x00\x00\x00\x08\x00\x00\x00\xd4\x0e\x00\x00\xf0\x0e\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x28\x0f\x00\x00\x01\x00\x00\x00\x01\x00\x00\x00\x01\x00\x00\x00\x03\x00\x00\x00\x20\x0f\x00\x00\x15\x00\x00\x00\x00\x0f\x00\x00\x15\x00\x00\x00\x40\x0f\x00\x00\x38\x0f\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x12\x00\x00\x00\x00\x00\x00\x00\x01\x00\x00\x00\x00\x00\x00\x00\x01\x00\x00\x00\x65\x00\x00\x00\x70\x00\x00\x00\x02\x00\x00\x00\x22\x00\x00\x00\x04\x02\x00\x00\x03\x00\x00\x00\x17\x00\x00\x00\x8c\x02\x00\x00" +
  b"\x04\x00\x00\x00\x0f\x00\x00\x00\xa0\x03\x00\x00\x05\x00\x00\x00\x22\x00\x00\x00\x18\x04\x00\x00\x06\x00\x00\x00\x05\x00\x00\x00\x28\x05\x00\x00\x01\x20\x00\x00\x0b\x00\x00\x00\xc8\x05\x00\x00\x03\x20\x00\x00\x09\x00\x00\x00\x76\x07\x00\x00\x01\x10\x00\x00\x06\x00\x00\x00\xa4\x07\x00\x00\x02\x20\x00\x00\x65\x00\x00\x00\xd2\x07\x00\x00\x04\x20\x00\x00\x15\x00\x00\x00\xbe\x0c\x00\x00\x00\x20\x00\x00\x05\x00\x00\x00\xe1\x0d\x00\x00\x05\x20\x00\x00\x01\x00\x00\x00\x89\x0e\x00\x00\x03\x10\x00\x00\x0d\x00\x00\x00\xac\x0e\x00\x00\x02\x10\x00\x00\x01\x00\x00\x00\x40\x0f\x00\x00\x06\x20\x00\x00\x05\x00\x00\x00\x4c\x0f\x00\x00\x00\x10\x00\x00\x01\x00\x00\x00\xcc\x0f\x00\x00"
}

///|
/// 程序化 fixture：四类注解目录结构（class/field/method/parameter）。
test "sem annotations: 程序化 fixture 四类注解目录" {
  let fx = sem_build_dex()
  let data = sem_fixture_bytes(fx)
  let dir = match @dex.class_annotations(data, 0) {
    Some(d) => d
    None => fail("class_annotations 应返回 Some")
  }
  sem_check_eq(
    dir.class_annotations.annotations.length(),
    1,
    msg="类注解 1 个",
  )
  sem_check_eq(dir.field_annotations.length(), 1, msg="字段注解 1 条目")
  sem_check_eq(dir.field_annotations[0].field_index, 2, msg="field_idx=a")
  sem_check_eq(dir.method_annotations.length(), 1, msg="方法注解 1 条目")
  sem_check_eq(dir.method_annotations[0].method_index, 0, msg="method_idx=m")
  sem_check_eq(
    dir.method_annotations[0].annotations.annotations.length(),
    2,
    msg="方法 2 个注解",
  )
  sem_check_eq(
    dir.parameter_annotations.length(),
    1,
    msg="参数注解 1 条目",
  )
  sem_check_eq(dir.parameter_annotations[0].method_index, 1, msg="method_idx=n")
  sem_check_eq(
    dir.parameter_annotations[0].parameters.length(),
    2,
    msg="ref_list size=2",
  )
  sem_check_eq(
    dir.parameter_annotations[0].parameters[0].annotations.length(),
    1,
    msg="参数 0 有注解",
  )
  sem_check_eq(
    dir.parameter_annotations[0].parameters[1].annotations.length(),
    0,
    msg="参数 1 偏移 0 → 空集",
  )
  // 注解类型与可见性
  let a1 = dir.class_annotations.annotations[0]
  sem_check(
    a1.visibility is @dex.AnnotationVisibility::VisibilityRuntime,
    msg="RUNTIME",
  )
  sem_check_eq(a1.annotation.type_descriptor, "LAnno;", msg="类注解类型")
  let a2 = dir.field_annotations[0].annotations.annotations[0]
  sem_check(
    a2.visibility is @dex.AnnotationVisibility::VisibilityBuild,
    msg="BUILD",
  )
  let a3 = dir.method_annotations[0].annotations.annotations[0]
  sem_check(
    a3.visibility is @dex.AnnotationVisibility::VisibilitySystem,
    msg="SYSTEM",
  )
  sem_check_eq(a3.annotation.elements[0].name, "e0")
}

///|
/// 程序化 fixture：encoded_value 全类型（含 VALUE_FIELD/METHOD/ENUM/NULL 与
/// 最小宽度编码：short/long 1 字节、int 3 字节、float/double 左对齐 2 字节）。
test "sem annotations: encoded_value 全类型解码" {
  let fx = sem_build_dex()
  let dir = match @dex.class_annotations(sem_fixture_bytes(fx), 0) {
    Some(d) => d
    None => fail("class_annotations 应返回 Some")
  }
  let elems = dir.class_annotations.annotations[0].annotation.elements
  sem_check_eq(elems.length(), 16, msg="16 个元素")
  sem_check_eq(elems[0].name, "e0")
  match elems[0].value {
    @dex.EncodedValue::ValueByte(x) => sem_check_eq(x, -1, msg="e0 byte")
    _ => fail("e0 应为 ValueByte")
  }
  sem_check_eq(elems[1].name, "e1")
  match elems[1].value {
    @dex.EncodedValue::ValueShort(x) =>
      sem_check_eq(x, -2, msg="e1 short 1 字节符号扩展")
    _ => fail("e1 应为 ValueShort")
  }
  match elems[2].value {
    @dex.EncodedValue::ValueChar(x) =>
      sem_check_eq(x, 255, msg="e2 char 零扩展")
    _ => fail("e2 应为 ValueChar")
  }
  match elems[3].value {
    @dex.EncodedValue::ValueInt(x) =>
      sem_check_eq(x, -123456, msg="e3 int 3 字节")
    _ => fail("e3 应为 ValueInt")
  }
  match elems[4].value {
    @dex.EncodedValue::ValueLong(x) =>
      sem_check_eq(x, -2L, msg="e4 long 1 字节")
    _ => fail("e4 应为 ValueLong")
  }
  match elems[5].value {
    @dex.EncodedValue::ValueFloat(x) =>
      sem_check_eq(x, 3.5, msg="e5 float 左对齐")
    _ => fail("e5 应为 ValueFloat")
  }
  match elems[6].value {
    @dex.EncodedValue::ValueDouble(x) =>
      sem_check_eq(x, -2.25, msg="e6 double 左对齐")
    _ => fail("e6 应为 ValueDouble")
  }
  match elems[7].value {
    @dex.EncodedValue::ValueString(x) => sem_check_eq(x, "bar", msg="e7 string")
    _ => fail("e7 应为 ValueString")
  }
  match elems[8].value {
    @dex.EncodedValue::ValueType(x) => sem_check_eq(x, "LKind;", msg="e8 type")
    _ => fail("e8 应为 ValueType")
  }
  match elems[9].value {
    @dex.EncodedValue::ValueField(x) =>
      sem_check_eq(x, "LTest;->fld:I", msg="e9 field")
    _ => fail("e9 应为 ValueField")
  }
  match elems[10].value {
    @dex.EncodedValue::ValueMethod(x) =>
      sem_check_eq(x, "LAnno;->m2()V", msg="e10 method")
    _ => fail("e10 应为 ValueMethod")
  }
  match elems[11].value {
    @dex.EncodedValue::ValueEnum(x) =>
      sem_check_eq(x, "LKind;->VAL:LKind;", msg="e11 enum")
    _ => fail("e11 应为 ValueEnum")
  }
  match elems[14].value {
    @dex.EncodedValue::ValueNull => ()
    _ => fail("e14 应为 ValueNull")
  }
  match elems[15].value {
    @dex.EncodedValue::ValueBoolean(x) =>
      sem_check_eq(x, false, msg="e15 boolean false（arg=0）")
    _ => fail("e15 应为 ValueBoolean")
  }
}

///|
/// 程序化 fixture：数组（含 NULL/BOOL 元素）与嵌套注解（VALUE_ANNOTATION）。
test "sem annotations: 嵌套注解与数组" {
  let fx = sem_build_dex()
  let dir = match @dex.class_annotations(sem_fixture_bytes(fx), 0) {
    Some(d) => d
    None => fail("class_annotations 应返回 Some")
  }
  let elems = dir.class_annotations.annotations[0].annotation.elements
  match elems[12].value {
    @dex.EncodedValue::ValueArray(items) => {
      sem_check_eq(items.length(), 3, msg="数组 3 元素")
      match items[0] {
        @dex.EncodedValue::ValueInt(x) => sem_check_eq(x, 1)
        _ => fail("数组[0] 应为 ValueInt")
      }
      match items[1] {
        @dex.EncodedValue::ValueNull => ()
        _ => fail("数组[1] 应为 ValueNull")
      }
      match items[2] {
        @dex.EncodedValue::ValueBoolean(x) => sem_check_eq(x, true)
        _ => fail("数组[2] 应为 ValueBoolean")
      }
    }
    _ => fail("e12 应为 ValueArray")
  }
  match elems[13].value {
    @dex.EncodedValue::ValueAnnotation(ann) => {
      sem_check_eq(ann.type_descriptor, "LAnno;", msg="嵌套注解类型")
      sem_check_eq(ann.elements.length(), 1, msg="嵌套注解 1 元素")
      sem_check_eq(ann.elements[0].name, "value")
      match ann.elements[0].value {
        @dex.EncodedValue::ValueString(x) => sem_check_eq(x, "x")
        _ => fail("嵌套元素应为 ValueString")
      }
    }
    _ => fail("e13 应为 ValueAnnotation")
  }
}

///|
/// 真实样本（AnnoSample.dex）：LAnnoSample$Target; 类注解 @Meta 全值
/// 与 dexdump -d -a 输出逐值对照。
test "sem annotations: 真实样本 AnnoSample @Meta 类注解全值" {
  let data = sem_fixture_anno_dex()
  let dir = match @dex.class_annotations(data, 3) {
    Some(d) => d
    None => fail("Target 应有注解目录")
  }
  let anns = dir.class_annotations.annotations
  sem_check_eq(anns.length(), 3, msg="Target 3 个类注解")
  sem_check(
    anns[0].visibility is @dex.AnnotationVisibility::VisibilityRuntime,
    msg="RUNTIME",
  )
  sem_check_eq(anns[0].annotation.type_descriptor, "LAnnoSample$Meta;")
  let elems = anns[0].annotation.elements
  sem_check_eq(elems.length(), 13, msg="@Meta 13 元素")
  // 元素按 name_idx 升序（与 dexdump 打印序一致）
  sem_check_eq(elems[0].name, "arr")
  sem_check_eq(elems[1].name, "b")
  sem_check_eq(elems[12].name, "sub")
  match elems[0].value {
    @dex.EncodedValue::ValueArray(items) => {
      sem_check_eq(items.length(), 3, msg="arr={ 1 -2 3 }")
      match items[1] {
        @dex.EncodedValue::ValueInt(x) => sem_check_eq(x, -2)
        _ => fail("arr[1] 应为 int")
      }
    }
    _ => fail("arr 应为 ValueArray")
  }
  match elems[1].value {
    @dex.EncodedValue::ValueByte(x) => sem_check_eq(x, -8, msg="b=-8")
    _ => fail("b 应为 ValueByte")
  }
  match elems[2].value {
    @dex.EncodedValue::ValueChar(x) => sem_check_eq(x, 90, msg="c=90 ('Z')")
    _ => fail("c 应为 ValueChar")
  }
  match elems[3].value {
    @dex.EncodedValue::ValueType(x) =>
      sem_check_eq(x, "Ljava/lang/String;", msg="cls")
    _ => fail("cls 应为 ValueType")
  }
  match elems[4].value {
    @dex.EncodedValue::ValueDouble(x) => sem_check_eq(x, -2.25, msg="d=-2.25")
    _ => fail("d 应为 ValueDouble")
  }
  match elems[5].value {
    @dex.EncodedValue::ValueFloat(x) => sem_check_eq(x, 3.5, msg="f=3.5")
    _ => fail("f 应为 ValueFloat")
  }
  match elems[6].value {
    @dex.EncodedValue::ValueBoolean(x) => sem_check_eq(x, true, msg="flag=true")
    _ => fail("flag 应为 ValueBoolean")
  }
  match elems[7].value {
    @dex.EncodedValue::ValueInt(x) => sem_check_eq(x, -123456, msg="i=-123456")
    _ => fail("i 应为 ValueInt")
  }
  match elems[8].value {
    @dex.EncodedValue::ValueEnum(x) =>
      sem_check_eq(
        x,
        "LAnnoSample$Kind;->BETA:LAnnoSample$Kind;",
        msg="kind=BETA",
      )
    _ => fail("kind 应为 ValueEnum")
  }
  match elems[9].value {
    @dex.EncodedValue::ValueLong(x) =>
      sem_check_eq(x, 81985529216486895L, msg="l=0x123456789ABCDEF")
    _ => fail("l 应为 ValueLong")
  }
  match elems[10].value {
    @dex.EncodedValue::ValueShort(x) => sem_check_eq(x, -300, msg="s=-300")
    _ => fail("s 应为 ValueShort")
  }
  match elems[11].value {
    @dex.EncodedValue::ValueString(x) =>
      sem_check_eq(x, "anno-string", msg="str")
    _ => fail("str 应为 ValueString")
  }
  match elems[12].value {
    @dex.EncodedValue::ValueAnnotation(sub) => {
      sem_check_eq(
        sub.type_descriptor,
        "LAnnoSample$Sub;",
        msg="sub 嵌套注解",
      )
      sem_check_eq(sub.elements.length(), 2, msg="sub kind+value")
      sem_check_eq(sub.elements[0].name, "kind")
      match sub.elements[0].value {
        @dex.EncodedValue::ValueEnum(x) =>
          sem_check_eq(x, "LAnnoSample$Kind;->BETA:LAnnoSample$Kind;")
        _ => fail("sub.kind 应为 ValueEnum")
      }
      match sub.elements[1].value {
        @dex.EncodedValue::ValueString(x) => sem_check_eq(x, "nested")
        _ => fail("sub.value 应为 ValueString")
      }
    }
    _ => fail("sub 应为 ValueAnnotation")
  }
  // 其余两个类注解：EnclosingClass（VALUE_TYPE）/ InnerClass（int + string）
  sem_check_eq(
    anns[1].annotation.type_descriptor,
    "Ldalvik/annotation/EnclosingClass;",
  )
  sem_check(anns[1].visibility is @dex.AnnotationVisibility::VisibilitySystem)
  match anns[1].annotation.elements[0].value {
    @dex.EncodedValue::ValueType(x) => sem_check_eq(x, "LAnnoSample;")
    _ => fail("EnclosingClass.value 应为 ValueType")
  }
  sem_check_eq(
    anns[2].annotation.type_descriptor,
    "Ldalvik/annotation/InnerClass;",
  )
  sem_check_eq(anns[2].annotation.elements[0].name, "accessFlags")
  match anns[2].annotation.elements[0].value {
    @dex.EncodedValue::ValueInt(x) => sem_check_eq(x, 9, msg="accessFlags=9")
    _ => fail("accessFlags 应为 ValueInt")
  }
  match anns[2].annotation.elements[1].value {
    @dex.EncodedValue::ValueString(x) =>
      sem_check_eq(x, "Target", msg="InnerClass.name")
    _ => fail("name 应为 ValueString")
  }
}

///|
/// 真实样本（AnnoSample.dex）：AnnotationDefault（默认值数组）、Signature（字符串数组）、
/// Throws（类型数组）、MemberClasses（类型数组）——dexdump -a 对照。
test "sem annotations: 真实样本 AnnoSample 系统注解数组值" {
  let data = sem_fixture_anno_dex()
  // LAnnoSample$Meta;：AnnotationDefault 的 value 为 13 个元素默认值数组
  let meta = match @dex.class_annotations(data, 1) {
    Some(d) => d
    None => fail("Meta 应有注解目录")
  }
  sem_check_eq(
    meta.class_annotations.annotations.length(),
    4,
    msg="Meta 4 个类注解",
  )
  let defaults = meta.class_annotations.annotations[0]
  sem_check_eq(
    defaults.annotation.type_descriptor,
    "Ldalvik/annotation/AnnotationDefault;",
  )
  sem_check(defaults.visibility is @dex.AnnotationVisibility::VisibilitySystem)
  sem_check_eq(defaults.annotation.elements[0].name, "value")
  // AnnotationDefault.value 是**嵌套注解**（VALUE_ANNOTATION）：类型为被注解的
  // 注解接口 LAnnoSample$Meta;，13 个元素即各方法的默认值（dexdump `value=…;` 后
  // 逐个展开 `name=value` 正是嵌套注解显示法）。
  match defaults.annotation.elements[0].value {
    @dex.EncodedValue::ValueAnnotation(meta_defaults) => {
      sem_check_eq(
        meta_defaults.type_descriptor,
        "LAnnoSample$Meta;",
        msg="默认值宿主类型",
      )
      sem_check_eq(
        meta_defaults.elements.length(),
        13,
        msg="13 个默认值（按方法名序）",
      )
      sem_check_eq(meta_defaults.elements[0].name, "arr")
      match meta_defaults.elements[0].value {
        @dex.EncodedValue::ValueArray(inner) =>
          sem_check_eq(inner.length(), 0, msg="arr 默认空数组")
        _ => fail("默认值[0] 应为空数组")
      }
      match meta_defaults.elements[1].value {
        @dex.EncodedValue::ValueByte(x) => sem_check_eq(x, 0, msg="b 默认 0")
        _ => fail("默认值[1] 应为 byte")
      }
      match meta_defaults.elements[8].value {
        @dex.EncodedValue::ValueEnum(x) =>
          sem_check_eq(
            x,
            "LAnnoSample$Kind;->ALPHA:LAnnoSample$Kind;",
            msg="kind 默认 ALPHA",
          )
        _ => fail("默认值[8] 应为 ValueEnum")
      }
      match meta_defaults.elements[12].value {
        @dex.EncodedValue::ValueAnnotation(sub) => {
          sem_check_eq(sub.type_descriptor, "LAnnoSample$Sub;")
          sem_check_eq(
            sub.elements.length(),
            1,
            msg="@Sub(\"none\") 只编码非默认元素",
          )
          match sub.elements[0].value {
            @dex.EncodedValue::ValueString(x) => sem_check_eq(x, "none")
            _ => fail("sub.value 应为 ValueString")
          }
        }
        _ => fail("默认值[12] 应为嵌套注解")
      }
    }
    _ =>
      fail("AnnotationDefault.value 应为 ValueAnnotation（嵌套注解）")
  }
  // LAnnoSample$Kind;：Signature 字符串数组 + InnerClass
  let kind = match @dex.class_annotations(data, 0) {
    Some(d) => d
    None => fail("Kind 应有注解目录")
  }
  let sig = kind.class_annotations.annotations[2]
  sem_check_eq(sig.annotation.type_descriptor, "Ldalvik/annotation/Signature;")
  match sig.annotation.elements[0].value {
    @dex.EncodedValue::ValueArray(items) => {
      sem_check_eq(items.length(), 3, msg="Signature 3 个字符串")
      match items[0] {
        @dex.EncodedValue::ValueString(x) => sem_check_eq(x, "Ljava/lang/Enum<")
        _ => fail("Signature[0] 应为 string")
      }
      match items[2] {
        @dex.EncodedValue::ValueString(x) => sem_check_eq(x, ">;")
        _ => fail("Signature[2] 应为 string")
      }
    }
    _ => fail("Signature.value 应为 ValueArray")
  }
  // LAnnoSample;：MemberClasses 类型数组（dexdump 顺序 Target/Meta/Sub/Kind）
  let root = match @dex.class_annotations(data, 4) {
    Some(d) => d
    None => fail("AnnoSample 应有注解目录")
  }
  let member_ann = root.class_annotations.annotations[0]
  sem_check_eq(
    member_ann.annotation.type_descriptor,
    "Ldalvik/annotation/MemberClasses;",
  )
  match member_ann.annotation.elements[0].value {
    @dex.EncodedValue::ValueArray(items) => {
      sem_check_eq(items.length(), 4, msg="MemberClasses 4 个类型")
      match items[0] {
        @dex.EncodedValue::ValueType(x) =>
          sem_check_eq(x, "LAnnoSample$Target;")
        _ => fail("MemberClasses[0] 应为 type")
      }
      match items[3] {
        @dex.EncodedValue::ValueType(x) => sem_check_eq(x, "LAnnoSample$Kind;")
        _ => fail("MemberClasses[3] 应为 type")
      }
    }
    _ => fail("MemberClasses.value 应为 ValueArray")
  }
  // methodAnno 的 Throws：类型数组
  let target = match @dex.class_annotations(data, 3) {
    Some(d) => d
    None => fail("Target 应有注解目录")
  }
  let throws = target.method_annotations[0].annotations.annotations[1]
  sem_check_eq(throws.annotation.type_descriptor, "Ldalvik/annotation/Throws;")
  match throws.annotation.elements[0].value {
    @dex.EncodedValue::ValueArray(items) =>
      match items[0] {
        @dex.EncodedValue::ValueType(x) =>
          sem_check_eq(x, "Ljava/io/IOException;")
        _ => fail("Throws[0] 应为 type")
      }
    _ => fail("Throws.value 应为 ValueArray")
  }
}

///|
/// 真实样本（AnnoSample.dex）：字段/方法/参数注解目录（field@3、method@21）。
test "sem annotations: 真实样本 AnnoSample 字段/方法/参数注解" {
  let data = sem_fixture_anno_dex()
  let dir = match @dex.class_annotations(data, 3) {
    Some(d) => d
    None => fail("Target 应有注解目录")
  }
  sem_check_eq(dir.field_annotations.length(), 1)
  sem_check_eq(
    dir.field_annotations[0].field_index,
    3,
    msg="fieldAnno = field@3",
  )
  match
    dir.field_annotations[0].annotations.annotations[0].annotation.elements[0].value {
    @dex.EncodedValue::ValueInt(x) => sem_check_eq(x, 7, msg="i=7")
    _ => fail("字段注解值应为 int")
  }
  sem_check_eq(dir.method_annotations.length(), 1)
  sem_check_eq(
    dir.method_annotations[0].method_index,
    21,
    msg="methodAnno = method@21",
  )
  let manns = dir.method_annotations[0].annotations.annotations
  sem_check_eq(manns.length(), 3, msg="Meta/Throws/Deprecated")
  sem_check_eq(manns[0].annotation.type_descriptor, "LAnnoSample$Meta;")
  match manns[0].annotation.elements[0].value {
    @dex.EncodedValue::ValueString(x) => sem_check_eq(x, "on-method")
    _ => fail("Meta.str 应为 string")
  }
  sem_check_eq(manns[2].annotation.type_descriptor, "Ljava/lang/Deprecated;")
  sem_check_eq(
    manns[2].annotation.elements.length(),
    0,
    msg="Deprecated 无元素",
  )
  sem_check(manns[2].visibility is @dex.AnnotationVisibility::VisibilityRuntime)
  sem_check_eq(dir.parameter_annotations.length(), 1)
  sem_check_eq(dir.parameter_annotations[0].method_index, 21)
  let params = dir.parameter_annotations[0].parameters
  sem_check_eq(params.length(), 2, msg="两个形参")
  match params[0].annotations[0].annotation.elements[0].value {
    @dex.EncodedValue::ValueInt(x) => sem_check_eq(x, 1, msg="p1 注解 i=1")
    _ => fail("参数注解值应为 int")
  }
  match params[1].annotations[0].annotation.elements[0].value {
    @dex.EncodedValue::ValueInt(x) => sem_check_eq(x, 2, msg="p2 注解 i=2")
    _ => fail("参数注解值应为 int")
  }
}

///|
/// 受控样本（fx-anno classes.dex）：VALUE_METHOD（EnclosingMethod）、
/// VALUE_NULL（InnerClass.name，匿名类）与 MethodParameters 数组。
test "sem annotations: 受控样本 fx-anno 系统注解" {
  let data = fixture_fx_anno_dex()
  let dir = match @dex.class_annotations(data, 3) {
    Some(d) => d
    None => fail("FxAnno$1 应有注解目录")
  }
  let anns = dir.class_annotations.annotations
  sem_check_eq(anns.length(), 2, msg="EnclosingMethod + InnerClass")
  sem_check_eq(
    anns[0].annotation.type_descriptor,
    "Ldalvik/annotation/EnclosingMethod;",
  )
  match anns[0].annotation.elements[0].value {
    @dex.EncodedValue::ValueMethod(x) =>
      sem_check(x.contains("run"), msg="EnclosingMethod.value=run 方法引用")
    _ => fail("EnclosingMethod.value 应为 ValueMethod（0x1a）")
  }
  sem_check_eq(
    anns[1].annotation.type_descriptor,
    "Ldalvik/annotation/InnerClass;",
  )
  sem_check_eq(anns[1].annotation.elements[0].name, "accessFlags")
  match anns[1].annotation.elements[0].value {
    @dex.EncodedValue::ValueInt(x) => sem_check_eq(x, 0, msg="accessFlags=0")
    _ => fail("accessFlags 应为 ValueInt")
  }
  match anns[1].annotation.elements[1].value {
    @dex.EncodedValue::ValueNull => ()
    _ => fail("InnerClass.name 应为 ValueNull（匿名类）")
  }
  sem_check_eq(dir.method_annotations.length(), 2, msg="<init> + accept")
  sem_check_eq(
    dir.method_annotations[0].method_index,
    0,
    msg="<init> = method@0",
  )
  sem_check_eq(
    dir.method_annotations[1].method_index,
    1,
    msg="accept = method@1",
  )
  let mp = dir.method_annotations[0].annotations.annotations[0]
  sem_check_eq(
    mp.annotation.type_descriptor,
    "Ldalvik/annotation/MethodParameters;",
  )
  match mp.annotation.elements[0].value {
    @dex.EncodedValue::ValueArray(items) =>
      match items[0] {
        @dex.EncodedValue::ValueInt(x) =>
          sem_check_eq(x, 32784, msg="accessFlags={32784}")
        _ => fail("应为 int")
      }
    _ => fail("accessFlags 应为 ValueArray")
  }
  match mp.annotation.elements[1].value {
    @dex.EncodedValue::ValueArray(items) =>
      match items[0] {
        @dex.EncodedValue::ValueString(s) =>
          sem_check_eq(s, "this$0", msg="names={ this$0 }（-parameters）")
        _ => fail("names[0] 应为 ValueString")
      }
    _ => fail("names 应为 ValueArray")
  }
}

///|
/// 公开入口：annotation_set / annotation_item 按偏移解码（与目录解码一致）。
test "sem annotations: annotation_set / annotation_item 公开入口" {
  let fx = sem_build_dex()
  let data = sem_fixture_bytes(fx)
  let set = @dex.annotation_set(data, fx.ann_s1_off)
  sem_check_eq(set.annotations.length(), 1, msg="annotation_set 尺寸")
  sem_check_eq(set.annotations[0].annotation.type_descriptor, "LAnno;")
  let item = @dex.annotation_item(data, fx.ann_a1_off)
  sem_check(item.visibility is @dex.AnnotationVisibility::VisibilityRuntime)
  sem_check_eq(
    item.annotation.elements.length(),
    16,
    msg="annotation_item 16 元素",
  )
}

///|
/// 错误路径：坏 visibility、保留 value_type、截断输入、class_index 越界——
/// 一律抛 DexError 而非 panic。
test "sem annotations: 错误路径" {
  let fx = sem_build_dex()
  // 坏 visibility（=3）
  let arr1 = fx.arr.copy()
  arr1[fx.ann_a1_off] = (0x03).to_byte()
  sem_b_fix_checksum(arr1)
  let mut got1 = false
  ignore(@dex.annotation_item(Bytes::from_array(arr1), fx.ann_a1_off)) catch {
    @dex.DexError::BadTableOffset(_, _) => got1 = true
    _ => ()
  }
  sem_check(got1, msg="坏 visibility 应报 BadTableOffset")
  // 保留 value_type（e1 的 format 字节改为 0x01）
  let arr2 = fx.arr.copy()
  arr2[fx.ann_a1_e1_off] = (0x01).to_byte()
  sem_b_fix_checksum(arr2)
  let mut got2 = false
  ignore(@dex.annotation_item(Bytes::from_array(arr2), fx.ann_a1_off)) catch {
    @dex.DexError::BadTableOffset(_, _) => got2 = true
    _ => ()
  }
  sem_check(got2, msg="保留 value_type 应报 BadTableOffset")
  // 截断输入
  let short : Array[Byte] = []
  for i in 0..<300 {
    short.push(fx.arr[i])
  }
  let mut got3 = false
  ignore(@dex.class_annotations(Bytes::from_array(short), 0)) catch {
    _ => got3 = true
  }
  sem_check(got3, msg="截断输入应抛 DexError")
  // class_index 越界
  let data = sem_fixture_bytes(fx)
  let mut got4 = false
  ignore(@dex.class_annotations(data, 2)) catch {
    @dex.DexError::InvalidIndex(kind, idx) => {
      sem_check(kind is @dex.TableKind::ClassDef, msg="InvalidIndex(ClassDef)")
      sem_check_eq(idx, 2)
      got4 = true
    }
    _ => ()
  }
  sem_check(got4, msg="class_index 越界应报 InvalidIndex")
}

///|
/// `EncodedValue` 变体标签（索引等价性比对用；该 enum 未派生 Eq，
/// 与 `xref_kind_label` 同思路，只比较可观察标量）。
fn sem_value_tag(v : @dex.EncodedValue) -> Int32 {
  match v {
    @dex.EncodedValue::ValueByte(_) => 0
    @dex.EncodedValue::ValueShort(_) => 1
    @dex.EncodedValue::ValueChar(_) => 2
    @dex.EncodedValue::ValueInt(_) => 3
    @dex.EncodedValue::ValueLong(_) => 4
    @dex.EncodedValue::ValueFloat(_) => 5
    @dex.EncodedValue::ValueDouble(_) => 6
    @dex.EncodedValue::ValueString(_) => 7
    @dex.EncodedValue::ValueType(_) => 8
    @dex.EncodedValue::ValueField(_) => 9
    @dex.EncodedValue::ValueMethod(_) => 10
    @dex.EncodedValue::ValueEnum(_) => 11
    @dex.EncodedValue::ValueMethodType(_) => 12
    @dex.EncodedValue::ValueMethodHandle(_) => 13
    @dex.EncodedValue::ValueArray(_) => 14
    @dex.EncodedValue::ValueAnnotation(_) => 15
    @dex.EncodedValue::ValueNull => 16
    @dex.EncodedValue::ValueBoolean(_) => 17
  }
}

///|
/// 索引化防回归（2026-11-09）：`annotations_index` 与单次入口在含注解 /
/// 静态初值的同一个 DEX 上逐类等价；旧入口签名与错误语义不变。
test "sem annotations: 索引与单次入口逐类等价" {
  let fx = sem_build_dex()
  let data = sem_fixture_bytes(fx)
  let index = @dex.annotations_index(data)
  for ci in 0..<2 {
    let legacy = @dex.class_annotations(data, ci)
    let indexed = index.class_annotations(ci)
    match (legacy, indexed) {
      (None, None) => ()
      (Some(a), Some(b)) => {
        sem_check_eq(
          a.class_annotations.annotations.length(),
          b.class_annotations.annotations.length(),
          msg="类注解数一致",
        )
        sem_check_eq(
          a.field_annotations.length(),
          b.field_annotations.length(),
          msg="字段注解条目数一致",
        )
        sem_check_eq(
          a.method_annotations.length(),
          b.method_annotations.length(),
          msg="方法注解条目数一致",
        )
        sem_check_eq(
          a.parameter_annotations.length(),
          b.parameter_annotations.length(),
          msg="形参注解条目数一致",
        )
        for i in 0..<a.class_annotations.annotations.length() {
          let ea = a.class_annotations.annotations[i].annotation
          let eb = b.class_annotations.annotations[i].annotation
          sem_check_eq(
            ea.type_descriptor,
            eb.type_descriptor,
            msg="类注解类型一致",
          )
          sem_check_eq(
            ea.elements.length(),
            eb.elements.length(),
            msg="注解元素数一致",
          )
          for j in 0..<ea.elements.length() {
            sem_check_eq(
              ea.elements[j].name,
              eb.elements[j].name,
              msg="元素名一致",
            )
            sem_check_eq(
              sem_value_tag(ea.elements[j].value),
              sem_value_tag(eb.elements[j].value),
              msg="元素值变体一致",
            )
          }
        }
      }
      _ => fail("索引与单次入口的 None/Some 不一致")
    }
    let sv_legacy = @dex.static_values(data, ci)
    let sv_indexed = index.static_values(ci)
    sem_check_eq(
      sv_legacy.length(),
      sv_indexed.length(),
      msg="静态初值条数一致",
    )
    for i in 0..<sv_legacy.length() {
      sem_check_eq(
        sem_value_tag(sv_legacy[i]),
        sem_value_tag(sv_indexed[i]),
        msg="静态初值变体一致",
      )
    }
  }
}

///|
/// 索引复用与错误语义：同一索引多次查询无状态残留；越界 / 截断输入
/// 的错误与单次入口一致（构建索引时完成头部校验）。
test "sem annotations: 索引复用与错误语义" {
  let fx = sem_build_dex()
  let data = sem_fixture_bytes(fx)
  let index = @dex.annotations_index(data)
  let first_ann = index.class_annotations(0)
  let first_sv = index.static_values(0)
  for _ in 0..<3 {
    let ann = index.class_annotations(0)
    let sv = index.static_values(0)
    match (first_ann, ann) {
      (None, None) => ()
      (Some(a), Some(b)) =>
        sem_check_eq(
          a.class_annotations.annotations.length(),
          b.class_annotations.annotations.length(),
          msg="复用索引后类注解数稳定",
        )
      _ => fail("复用索引后 None/Some 漂移")
    }
    sem_check_eq(
      first_sv.length(),
      sv.length(),
      msg="复用索引后静态初值数稳定",
    )
  }
  let mut got_index = false
  ignore(index.class_annotations(2)) catch {
    @dex.DexError::InvalidIndex(kind, idx) => {
      sem_check(
        kind is @dex.TableKind::ClassDef,
        msg="索引 InvalidIndex(ClassDef)",
      )
      sem_check_eq(idx, 2)
      got_index = true
    }
    _ => ()
  }
  sem_check(got_index, msg="索引越界应报 InvalidIndex")
  let short : Array[Byte] = []
  for i in 0..<300 {
    short.push(fx.arr[i])
  }
  let short_bytes = Bytes::from_array(short)
  let mut got_build = false
  ignore(@dex.annotations_index(short_bytes)) catch {
    _ => got_build = true
  }
  sem_check(got_build, msg="截断输入构建索引应抛 DexError")
  let mut got_legacy = false
  ignore(@dex.class_annotations(short_bytes, 0)) catch {
    _ => got_legacy = true
  }
  sem_check(got_legacy, msg="截断输入单次入口应抛 DexError")
}
