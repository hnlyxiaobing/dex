///|
/// dex-cli 用法边界白盒测试（2026-11-30，WS-6a）。
///
/// `--method` 越界（>= method_ids_size 或负值）属用法错误，CLI 退出码 2；
/// 「索引合法但该方法无 code」仍是合法的空输出（退出码 0）。两条口径以
/// `method_ref_in_range` 的边界断言钉死。
test "cli: --method 越界判定" {
  // fx-multidex.classes.dex 的 method_ids_size = 22
  let n = 22
  assert_true(method_ref_in_range(0, n), msg="首个 method_ref 合法")
  assert_true(method_ref_in_range(21, n), msg="末个 method_ref 合法")
  assert_true(!method_ref_in_range(22, n), msg="method_ids_size 本身越界")
  assert_true(!method_ref_in_range(999, n), msg="远超范围越界")
  assert_true(!method_ref_in_range(-1, n), msg="负值越界")
  assert_true(
    !method_ref_in_range(0, 0),
    msg="空 method_ids 表任何索引均越界",
  )
}
