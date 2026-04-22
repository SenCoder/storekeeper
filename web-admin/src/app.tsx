import { history, useLocation } from '@umijs/max';
import type { RequestConfig, RunTimeLayoutConfig } from '@umijs/max';
import React, { useEffect, useState, useCallback } from 'react';
import { Dropdown, message, Select, Space } from 'antd';
import { LogoutOutlined, UserOutlined } from '@ant-design/icons';
import { API_BASE } from '@/config';

// Hide tenants route for non-superadmin (runs once at app init)
export function patchRoutes({ routes }: { routes: any }) {
  const role = localStorage.getItem('role');
  const isSuperadmin = role === 'superadmin';
  const isTenantAdmin = role === 'tenantadmin';

  for (const key in routes) {
    const route = routes[key];
    if (!route) continue;
    if (route.routes) {
      for (const child of route.routes) {
        if (child.path === '/tenants' && !isSuperadmin) {
          child.hideInMenu = true;
        }
        if (child.path === '/users' && !isTenantAdmin) {
          child.hideInMenu = true;
        }
      }
    } else {
      if (route.path === '/tenants' && !isSuperadmin) {
        route.hideInMenu = true;
      }
      if (route.path === '/users' && !isTenantAdmin) {
        route.hideInMenu = true;
      }
    }
  }
}

export const request: RequestConfig = {
  timeout: 10000,
  requestInterceptors: [
    (url: string, options: any) => {
      const token = localStorage.getItem('token');
      if (token) {
        return {
          url,
          options: {
            ...options,
            headers: { ...options.headers, Authorization: `Bearer ${token}` },
          },
        };
      }
      return { url, options };
    },
  ],
};

function getRoleText() {
  const role = localStorage.getItem('role');
  if (role === 'superadmin') return '超级管理员';
  if (role === 'tenantadmin') return '租户管理员';
  return '普通用户';
}

const pageTitleMap: Record<string, string> = {
  '/warehouses': '仓库管理',
  '/tenants': '租户管理',
  '/items': '物品管理',
  '/users': '用户管理',
  '/profile': '个人信息',
};

function UserDropdown() {
  return (
    <Dropdown
      menu={{
        items: [
          { key: 'profile', icon: <UserOutlined />, label: '个人信息' },
          { type: 'divider' },
          { key: 'logout', icon: <LogoutOutlined />, label: '退出登录', danger: true },
        ],
        onClick: ({ key }) => {
          if (key === 'profile') {
            history.push('/profile');
          } else {
            localStorage.removeItem('username');
            localStorage.removeItem('token');
            localStorage.removeItem('role');
            localStorage.removeItem('user_id');
            localStorage.removeItem('tenant_id');
            localStorage.removeItem('view_tenant_id');
            message.success('已退出登录');
            history.push('/login');
          }
        },
      }}
      trigger={['click']}
    >
      <div style={{
        display: 'flex',
        alignItems: 'center',
        gap: 6,
        cursor: 'pointer',
        padding: '6px 12px',
        borderRadius: 4,
        color: '#333',
        transition: 'background 0.2s',
      }}
        onMouseEnter={(e) => (e.currentTarget.style.background = 'rgba(0,0,0,0.04)')}
        onMouseLeave={(e) => (e.currentTarget.style.background = 'transparent')}
      >
        <UserOutlined />
        <span>{getRoleText()}</span>
      </div>
    </Dropdown>
  );
}


function TenantSelector() {
  const role = localStorage.getItem('role');
  if (role !== 'superadmin') return null;

  const [tenants, setTenants] = useState<{ id: number; name: string }[]>([]);
  const [selectedId, setSelectedId] = useState<string>(
    localStorage.getItem('view_tenant_id') || '_all',
  );

  const loadTenants = useCallback(async () => {
    try {
      const token = localStorage.getItem('token');
      const res = await fetch(`${API_BASE}/superadmin/tenants?page=1&page_size=100`, {
        headers: { Authorization: `Bearer ${token}` },
      });
      const data = await res.json();
      setTenants(data.data?.items || []);
    } catch {
      // silently fail
    }
  }, []);

  const refreshTenants = useCallback(() => { loadTenants(); }, [loadTenants]);

  useEffect(() => {
    loadTenants();
    window.addEventListener('tenantsChanged', refreshTenants);
    return () => window.removeEventListener('tenantsChanged', refreshTenants);
  }, [loadTenants, refreshTenants]);

  const handleChange = (value: string) => {
    if (value === '_all') {
      localStorage.removeItem('view_tenant_id');
    } else {
      localStorage.setItem('view_tenant_id', value);
    }
    setSelectedId(value);
    // Reload current page to refresh data
    window.location.reload();
  };

  const options = [
    { label: '全部租户', value: '_all' },
    ...tenants.map(t => ({ label: t.name, value: String(t.id) })),
  ];

  return (
    <Select
      value={selectedId}
      onChange={handleChange}
      options={options}
      style={{ width: 160, marginRight: 16 }}
    />
  );
}

function CustomHeader() {
  const location = useLocation();
  const title = pageTitleMap[location.pathname] || 'Storekeeper 管理后台';
  return (
    <div style={{
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'space-between',
      height: 64,
      padding: '0 24px',
      background: '#fff',
      borderBottom: '1px solid #f0f0f0',
      flexShrink: 0,
    }}>
      <span style={{ fontSize: 18, fontWeight: 600, color: '#1f1f1f' }}>
        {title}
      </span>
      <div style={{ display: 'flex', alignItems: 'center' }}>
        <TenantSelector />
        <UserDropdown />
      </div>
    </div>
  );
}

export const layout: RunTimeLayoutConfig = () => ({
  navTheme: 'dark',
  layout: 'side',
  headerHeight: 0,
  pageTitleRender: () => false,
  rightContentRender: () => null,
  childrenRender: (dom, props) => (
    <div style={{ display: 'flex', flexDirection: 'column', height: '100vh' }}>
      <CustomHeader />
      <div style={{ flex: 1, overflow: 'auto' }}>{dom}</div>
    </div>
  ),
});
