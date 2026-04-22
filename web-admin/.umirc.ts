import { defineConfig } from '@umijs/max';

export default defineConfig({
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
