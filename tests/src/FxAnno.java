// 受控样本源码（tests/build-anno.ps1 构建）：注解 / 静态初值语义样本。
// 目标断言面（替代原 tvshell-debug 样本承担的语义覆盖点，见 tests/ASSETS.md）：
//   1) 匿名内部类 -> EnclosingMethod(VALUE_METHOD) + InnerClass(name=VALUE_NULL)；
//   2) javac -parameters -> dalvik/annotation/MethodParameters（形参名字数组）；
//   3) RUNTIME 可见的形参注解 -> annotation_directory.parameter_annotations；
//   4) static final String -> class_def.static_values（encoded_value VALUE_STRING）。
// 许可：Apache-2.0（本仓库同许可，受控自产，见 tests/ASSETS.md）。
package fx.anno;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

public final class FxAnno {
  /** 静态字符串初值 1：写入 static_values（field 序 = DEFAULT_URL, TAG）。 */
  public static final String DEFAULT_URL = "https://example.invalid/fx/anno.html";

  /** 静态字符串初值 2。 */
  public static final String TAG = "FXANNO";

  /** 运行期可见注解：方法 + 形参（写 method_annotations / parameter_annotations）。 */
  @Retention(RetentionPolicy.RUNTIME)
  @Target({ ElementType.METHOD, ElementType.PARAMETER })
  public @interface Note {
    String value();

    int level() default 0;
  }

  /** 回调接口（匿名实现的母类型）。 */
  public interface Sink {
    void accept(String s);
  }

  private String last;

  /**
   * 匿名内部类：FxAnno$1 带 EnclosingMethod（value=VALUE_METHOD 指向本方法）
   * 与 InnerClass（name=VALUE_NULL，匿名类无名字）；this$0 字段写入产生
   * field-write-instance 访问点。
   */
  public void run() {
    Sink sink =
        new Sink() {
          @Override
          public void accept(String s) {
            last = s;
          }
        };
    sink.accept(DEFAULT_URL);
  }

  /** -parameters：MethodParameters 名字数组；两个形参各带运行期注解。 */
  @Note("entry")
  public static String entry(
      @Note("raw") String raw, @Note(value = "flag", level = 2) int flag) {
    return raw + flag;
  }

  /** 无注解方法：作为 parameter_annotations 目录的对照组。 */
  public static int plain(int a, int b) {
    return a + b;
  }
}
