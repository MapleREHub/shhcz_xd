# Flutter 发布构建 ProGuard 规则。
# Flutter 引擎与插件自带的 consumer ProGuard 规则会自动合并，
# 这里只保留需要反射/序列化访问的类。

# Gson/JSON 反射场景兜底（本项目模型均为手写字段读取，仅作防御）
-keepattributes Signature
-keepattributes *Annotation*

# 不保留行号以外的调试信息（配合 --split-debug-info 混淆）
-renamesourcefileattribute SourceFile
