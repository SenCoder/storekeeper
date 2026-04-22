const API_BASE = 'http://localhost:8080/api';

function authHeaders() {
  const token = localStorage.getItem('token');
  return token ? { Authorization: `Bearer ${token}` } : {};
}

function request(url: string, options: any = {}) {
  // Inject tenant_id for tenant-scoped APIs
  const tenantId = localStorage.getItem('view_tenant_id');
  const role = localStorage.getItem('role');
  if (tenantId && role === 'superadmin' && !options.method) {
    const tenantScoped = ['/warehouses', '/items', '/admin/users'];
    if (tenantScoped.some(path => url.includes(path))) {
      const sep = url.includes('?') ? '&' : '?';
      url += `${sep}tenant_id=${tenantId}`;
    }
  }

  return fetch(url, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      ...authHeaders(),
      ...options.headers,
    },
  }).then(async (res) => {
    const data = await res.json();
    if (data.code && data.code !== 200) {
      if (data.code === 401) {
        localStorage.removeItem('token');
        localStorage.removeItem('role');
        localStorage.removeItem('user_id');
        localStorage.removeItem('tenant_id');
        localStorage.removeItem('username');
        if (window.location.pathname !== '/login') {
          window.location.href = '/login';
        }
      }
      throw new Error(data.message || '请求失败');
    }
    return data;
  });
}

export async function getCaptcha() {
  return request(`${API_BASE}/auth/captcha`);
}

export async function login(username: string, password: string, captchaQuestion: string, captchaAnswer: string, captchaSignature: string) {
  return request(`${API_BASE}/auth/login`, {
    method: 'POST',
    body: JSON.stringify({
      username, password,
      captcha_question: captchaQuestion,
      captcha_answer: captchaAnswer,
      captcha_signature: captchaSignature,
    }),
  });
}

export async function changePassword(oldPassword: string, newPassword: string) {
  return request(`${API_BASE}/auth/password`, {
    method: 'PUT',
    body: JSON.stringify({ old_password: oldPassword, new_password: newPassword }),
  });
}

export async function register(username: string, password: string, captchaQuestion: string, captchaAnswer: string, captchaSignature: string) {
  return request(`${API_BASE}/auth/register`, {
    method: 'POST',
    body: JSON.stringify({
      username, password,
      captcha_question: captchaQuestion,
      captcha_answer: captchaAnswer,
      captcha_signature: captchaSignature,
    }),
  });
}

export async function getUsers(page = 1, pageSize = 20, tenantId?: string) {
  let url = `${API_BASE}/admin/users?page=${page}&page_size=${pageSize}`;
  if (tenantId) url += `&tenant_id=${tenantId}`;
  return request(url);
}

export async function getAvailableUsers(tenantId?: string) {
  let url = `${API_BASE}/admin/users/available`;
  if (tenantId) url += `?tenant_id=${tenantId}`;
  return request(url);
}

export async function assignUserToTenant(tenantId: string | null, userId: number, role: string) {
  const url = tenantId
    ? `${API_BASE}/admin/users/assign?tenant_id=${tenantId}`
    : `${API_BASE}/admin/users/assign`;
  return request(url, {
    method: 'POST',
    body: JSON.stringify({ user_id: userId, role }),
  });
}

export async function getUser(id: number) {
  return request(`${API_BASE}/admin/users/${id}`);
}

export async function updateUserRole(id: number, role: string) {
  return request(`${API_BASE}/admin/users/${id}/role`, {
    method: 'PUT',
    body: JSON.stringify({ role }),
  });
}

export async function removeUserFromTenant(id: number) {
  return request(`${API_BASE}/admin/users/${id}/remove`, {
    method: 'PUT',
  });
}

export async function resetUserPassword(id: number) {
  return request(`${API_BASE}/admin/users/${id}/reset-password`, {
    method: 'PUT',
  });
}

// Tenant management (superadmin only)
export async function getTenants(page = 1, pageSize = 20) {
  return request(`${API_BASE}/superadmin/tenants?page=${page}&page_size=${pageSize}`);
}

export async function getTenant(id: number) {
  return request(`${API_BASE}/superadmin/tenants/${id}`);
}

export async function createTenant(data: { name: string; description?: string }) {
  return request(`${API_BASE}/superadmin/tenants`, {
    method: 'POST',
    body: JSON.stringify(data),
  });
}

export async function updateTenant(id: number, data: { name: string; description?: string }) {
  return request(`${API_BASE}/superadmin/tenants/${id}`, {
    method: 'PUT',
    body: JSON.stringify(data),
  });
}

export async function deleteTenant(id: number) {
  return request(`${API_BASE}/superadmin/tenants/${id}`, {
    method: 'DELETE',
  });
}

export async function getWarehouses(params: { page?: number; page_size?: number; user_id?: string } = {}) {
  const qs = new URLSearchParams(params as any).toString();
  return request(`${API_BASE}/warehouses?${qs}`);
}

export async function getWarehouse(id: number) {
  return request(`${API_BASE}/warehouses/${id}`);
}

export async function createWarehouse(data: { name: string; address?: string; description?: string; tenant_id?: number }) {
  return request(`${API_BASE}/warehouses`, {
    method: 'POST',
    body: JSON.stringify(data),
  });
}

export async function updateWarehouse(id: number, data: { name: string; address?: string; description?: string }) {
  return request(`${API_BASE}/warehouses/${id}`, {
    method: 'PUT',
    body: JSON.stringify(data),
  });
}

export async function deleteWarehouse(id: number) {
  return request(`${API_BASE}/warehouses/${id}`, {
    method: 'DELETE',
  });
}

export async function getItems(params: {
  page?: number;
  page_size?: number;
  warehouse_id?: string;
  name?: string;
  code?: string;
  status?: string;
} = {}) {
  const qs = new URLSearchParams(params as any).toString();
  return request(`${API_BASE}/items?${qs}`);
}

export async function getItem(id: number) {
  return request(`${API_BASE}/items/${id}`);
}

export async function createItem(data: {
  warehouse_id: number;
  name: string;
  code?: string;
  quantity?: number;
  weight?: number;
  length?: number;
  width?: number;
  height?: number;
  image_urls?: string;
  attributes?: string;
}) {
  return request(`${API_BASE}/items`, {
    method: 'POST',
    body: JSON.stringify(data),
  });
}

export async function updateItem(id: number, data: {
  name?: string;
  code?: string;
  quantity?: number;
  weight?: number;
  length?: number;
  width?: number;
  height?: number;
  image_urls?: string;
  attributes?: string;
}) {
  return request(`${API_BASE}/items/${id}`, {
    method: 'PUT',
    body: JSON.stringify(data),
  });
}

export async function offshelfItem(id: number) {
  return request(`${API_BASE}/items/${id}/offshelf`, {
    method: 'PUT',
  });
}

export async function onshelfItem(id: number) {
  return request(`${API_BASE}/items/${id}/onshelf`, {
    method: 'PUT',
  });
}

export async function getOperationLogs(itemId: number, page = 1, pageSize = 20) {
  return request(`${API_BASE}/items/${itemId}/logs?page=${page}&page_size=${pageSize}`);
}

export async function getOssPresignedUrl(fileName: string) {
  return request(`${API_BASE}/oss/presigned-url?file_name=${fileName}`);
}
