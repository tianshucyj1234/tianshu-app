# 天枢 App · 上传前检查清单

每次修改代码 / 重新构建前，逐条过一遍。

## 一、构建流程（workflow）

- [ ] `flutter create` 会生成默认 `lib/main.dart`，**必须先备份再还原**
      → 已在 build.yml 里用 `/tmp/src` 备份实现
- [ ] `flutter-version` 与插件版本必须匹配
      → 当前 Flutter `3.29.2`
- [ ] 创建/修改 `.github/workflows/*` 需要令牌带 `workflow` 权限
- [ ] 改完 `pubspec.yaml` 必须 `flutter pub get`（workflow 已包含）

## 二、依赖（pubspec.yaml）

- [ ] 不要写死互相冲突的精确版本
      → 例子：`http 1.2.0` + `shared_preferences 2.3.2` 版本求解失败
- [ ] 用 `^` 允许小版本浮动：`http: ^1.2.0`
- [ ] 少用插件，能自己写就不引入（每个插件都可能带来 Kotlin/AGP 兼容问题）
- [ ] `web_socket_channel` 目前未使用，已移除

## 三、代码

- [ ] `lib/main.dart` 单文件包含：Api / 登录 / 首页 / 帖子详情
- [ ] 接口地址含端口：`https://www.tianshucyj.top:8443`
- [ ] 登录成功要保存 token（shared_preferences）

## 四、构建结果检查

- [ ] 打开 Actions → 点最新 run → 看 `build` 步骤
- [ ] 失败时找日志里的关键字：
      `FAILURE:` / `error:` / `version solving failed` / `Cannot infer`
- [ ] 成功后在页面底部 `Artifacts` 下载 `tianshu-apk`
- [ ] 下载的是 zip，需解压得到 `app-release.apk`

## 五、历史踩过的坑

| # | 现象 | 原因 | 解决 |
|---|------|------|------|
| 1 | 构建失败 | flutter create 覆盖 lib/main.dart | 备份 + 还原 |
| 2 | Kotlin 编译错误 | shared_preferences_android 2.4.7 太新 | Flutter 升到 3.29.2 |
| 3 | version solving failed | http 与 shared_preferences 精确版本冲突 | 改用 ^ 范围 |
| 4 | 上传 workflow 404 | 令牌缺 workflow 权限 | 令牌勾选 repo + workflow |
| 5 | App 打开 520 | 域名走了 Cloudflare 但回源端口不对 | DNS 改回阿里云，用 :8443 |
| 6 | App 白屏 | 打包地址漏了 :8443 | 地址必须写全端口 |
