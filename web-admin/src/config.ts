// API 服务地址，通过环境变量 API_BASE_URL 配置
// 开发环境可在 .env 文件中设置
export const API_BASE = process.env.API_BASE_URL || 'http://localhost:8080/api';
