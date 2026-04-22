# Storekeeper

仓库物品管理系统 — 一个完整的全栈解决方案。

## 环境要求

| 工具 | 版本要求 | 当前使用 |
|------|----------|----------|
| Go | >= 1.21 | 1.21 |
| Node.js | >= 18 | 18.20 |
| Flutter | >= 3.0 | 3.41 |
| Dart | >= 3.0 | 3.11 |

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

跨平台编译：
```bash
GOOS=linux GOARCH=amd64 go build -o storekeeper-backend cmd/server/main.go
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
cp .env.example .env  # 编辑 .env 设置 API_BASE_URL
npm run dev
```

## 配置说明

| 项目 | 配置方式 | 文件位置 |
|------|----------|----------|
| 后端 | `config.yaml` | `backend/configs/config.yaml` |
| 移动端 | `--dart-define=API_BASE_URL=xxx` | 编译时指定 |
| 管理后台 | `.env` 文件 | `web-admin/.env`（未提交到 Git） |

### 管理后台 API 地址

复制模板文件后修改：
```bash
cd web-admin
cp .env.example .env
```

`.env` 文件中设置：
```
API_BASE_URL=http://your-server:8080/api
```

生产环境构建：
```bash
API_BASE_URL=http://your-server:8080/api npm run build
```
