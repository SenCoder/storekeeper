import { readFileSync } from 'fs';

function parseEnv() {
  try {
    const content = readFileSync('.env', 'utf-8');
    const obj: Record<string, string> = {};
    for (const line of content.split('\n')) {
      const trimmed = line.trim();
      if (!trimmed || trimmed.startsWith('#')) continue;
      const [key, ...rest] = trimmed.split('=');
      obj[key.trim()] = rest.join('=').trim();
    }
    return obj;
  } catch {
    return {};
  }
}

const env = parseEnv();

import { defineConfig } from '@umijs/max';

export default defineConfig({
  define: {
    'process.env.API_BASE_URL': env.API_BASE_URL || 'http://8.208.22.17:8080/api',
  },
  antd: {},
  request: {},
  layout: {
    title: 'Storekeeper 管理后台',
  },
  routes: [
    {
      path: '/login',
      component: './login',
      layout: false,
    },
    {
      path: '/',
      redirect: '/warehouses',
    },
    {
      path: '/warehouses',
      name: '仓库管理',
      icon: 'database',
      component: './warehouses',
    },
    {
      path: '/items',
      name: '物品管理',
      icon: 'inbox',
      component: './items',
    },
    {
      path: '/users',
      name: '用户管理',
      icon: 'contacts',
      component: './users',
    },
    {
      path: '/tenants',
      name: '租户管理',
      icon: 'team',
      component: './tenants',
    },
    {
      path: '/profile',
      name: '个人信息',
      icon: 'user',
      component: './profile',
    },
  ],
  npmClient: 'npm',
});
