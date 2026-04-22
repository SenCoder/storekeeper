# Storekeeper

仓库物品管理系统 — 一个完整的全栈解决方案。

## 项目结构

| 目录 | 说明 |
|------|------|
| `backend/` | Go + Gin 后端，提供 RESTful API |
| `mobile_app/` | Flutter 移动端（iOS / Android） |
| `web-admin/` | Umi + Ant Design 管理后台 |

## 快速开始

### 后端

```bash
cd backend
cp configs/config.yaml.example configs/config.yaml  # 按需修改配置
go run cmd/server/main.go
```

### 移动端

```bash
cd mobile_app
flutter pub get
flutter run

# 自定义 API 地址
flutter build apk --release --dart-define=API_BASE_URL=https://your-api/api
```

### 管理后台

```bash
cd web-admin
npm install
npm run dev
```

## 配置说明

- 后端配置：复制 `backend/configs/config.yaml.example` 为 `config.yaml` 并修改（未提交到 Git）
- 移动端 API 地址：通过 `--dart-define=API_BASE_URL=xxx` 编译时指定
