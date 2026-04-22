# Storekeeper App

仓库物品管理系统的移动端应用（Flutter）。

## 配置

### API 服务地址

API 地址通过编译时环境变量 `API_BASE_URL` 配置，默认值为 `http://172.16.2.22:8080/api`。

开发环境使用默认地址，生产环境可通过 `--dart-define` 覆盖：

```bash
# 使用默认地址（开发环境）
flutter run

# 指定自定义 API 地址
flutter run --dart-define=API_BASE_URL=https://api.example.com/api

# 构建 APK 时指定地址
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com/api
```

## 功能

- 登录/注册（含验证码）
- 首页数据统计 & 物品搜索
- 仓库筛选 & 物品列表
- 物品详情（含二维码）
- 物品编辑 & 下架
- 扫一扫（扫描物品二维码）
- 个人中心

## 构建

```bash
# 安装依赖
flutter pub get

# 开发运行
flutter run

# 构建 Release APK
flutter build apk --release

# 构建自定义 API 地址的 APK
flutter build apk --release --dart-define=API_BASE_URL=https://your-api-domain/api
```
