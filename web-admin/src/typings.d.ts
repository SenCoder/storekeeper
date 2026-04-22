declare namespace API {
  interface CurrentUser {
    id: number;
    username: string;
    role: string;
    tenant_id: number;
  }

  interface LoginResponse {
    code: number;
    message: string;
    data: {
      token: string;
      role: string;
      id: number;
      tenant_id: number;
    };
  }

  interface PageResponse<T> {
    total: number;
    items: T[];
  }

  interface Tenant {
    id: number;
    name: string;
    description: string;
    created_at: string;
    updated_at: string;
  }

  interface User {
    id: number;
    tenant_id: number;
    username: string;
    role: string;
    created_at: string;
    updated_at: string;
  }

  interface Warehouse {
    id: number;
    tenant_id: number;
    name: string;
    address: string;
    description: string;
    tenant?: { id: number; name: string };
    created_at: string;
    updated_at: string;
  }

  interface Item {
    id: number;
    tenant_id: number;
    warehouse_id: number;
    name: string;
    code: string;
    quantity: number;
    weight: number;
    length: number;
    width: number;
    height: number;
    image_urls: string;
    attributes: string;
    status: string;
    created_at: string;
    updated_at: string;
  }

  interface OperationLog {
    id: number;
    item_id: number;
    operator_id: number;
    operation_type: string;
    field_changed: string;
    old_value: string;
    new_value: string;
    remark: string;
    created_at: string;
  }
}
