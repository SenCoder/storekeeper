import React, { useState, useEffect, useRef } from 'react';
import { PageContainer } from '@ant-design/pro-layout';
import { ProTable } from '@ant-design/pro-components';
import { Button, Modal, Form, Input, message, Popconfirm, Space, Select } from 'antd';
import { PlusOutlined, EditOutlined, DeleteOutlined, ReloadOutlined } from '@ant-design/icons';
import type { ActionType, ProColumns } from '@ant-design/pro-components';
import {
  getWarehouses,
  createWarehouse,
  updateWarehouse,
  deleteWarehouse,
  getTenants,
} from '@/services/api';

const API_BASE = 'http://localhost:8080/api';

export default function WarehousesPage() {
  const actionRef = React.useRef<ActionType>();
  const [modalVisible, setModalVisible] = useState(false);
  const [editingId, setEditingId] = useState<number>();
  const [form] = Form.useForm();
  const [tenants, setTenants] = useState<API.Tenant[]>([]);
  const isSuperAdmin = localStorage.getItem('role') === 'superadmin';

  const loadTenants = async () => {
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
  };

  useEffect(() => {
    if (isSuperAdmin) loadTenants();
  }, []);

  const columns: ProColumns<API.Warehouse>[] = [
    {
      title: '仓库名称',
      dataIndex: 'name',
      width: 150,
      ellipsis: true,
    },
    {
      title: '租户',
      dataIndex: 'tenant',
      width: 140,
      ellipsis: true,
      search: false,
      render: (_, record) => record.tenant?.name || '-',
    },
    {
      title: '地址',
      dataIndex: 'address',
      width: 200,
      ellipsis: true,
    },
    {
      title: '描述',
      dataIndex: 'description',
      width: 300,
      ellipsis: true,
      search: false,
    },
    {
      title: '创建时间',
      dataIndex: 'created_at',
      valueType: 'dateTime',
      width: 180,
      search: false,
    },
    {
      title: '操作',
      valueType: 'option',
      width: 120,
      render: (_, record) => (
        <Space size="middle">
          <Button
            type="link"
            size="small"
            icon={<EditOutlined />}
            onClick={() => handleEdit(record)}
          >
            编辑
          </Button>
          <Popconfirm
            title="确认删除此仓库？"
            description="删除后仓库下的物品也将无法查看"
            onConfirm={() => handleDelete(record.id)}
          >
            <Button type="link" danger size="small" icon={<DeleteOutlined />}>
              删除
            </Button>
          </Popconfirm>
        </Space>
      ),
    },
  ];

  const handleEdit = (record: API.Warehouse) => {
    setEditingId(record.id);
    form.setFieldsValue({ name: record.name, address: record.address, description: record.description });
    setModalVisible(true);
  };

  const handleDelete = async (id: number) => {
    try {
      await deleteWarehouse(id);
      message.success('删除成功');
      actionRef.current?.reload();
    } catch {
      message.error('删除失败');
    }
  };

  const handleSubmit = async () => {
    const values = await form.validateFields();
    try {
      if (editingId) {
        await updateWarehouse(editingId, values);
        message.success('更新成功');
      } else {
        await createWarehouse(values);
        message.success('创建成功');
      }
      setModalVisible(false);
      form.resetFields();
      actionRef.current?.reload();
    } catch {
      message.error('操作失败');
    }
  };

  const handleAdd = () => {
    setEditingId(undefined);
    form.resetFields();
    // Default to selected tenant in the tenant selector
    const viewTenantId = localStorage.getItem('view_tenant_id');
    if (viewTenantId && tenants.length > 0) {
      form.setFieldsValue({ tenant_id: Number(viewTenantId) });
    }
    setModalVisible(true);
  };

  return (
    <PageContainer>
      <ProTable<API.Warehouse>
        actionRef={actionRef}
        columns={columns}
        request={async (params) => {
          const res: any = await getWarehouses({
            page: params.current,
            page_size: params.pageSize,
            ...(params.name && { name: params.name }),
            ...(params.address && { address: params.address }),
          });
          return { data: res.data?.items || [], total: res.data?.total || 0 };
        }}
        rowKey="id"
        search={{
          labelWidth: 'auto',
        }}
        dateFormatter="string"
        toolBarRender={() => [
          <Button type="primary" icon={<PlusOutlined />} onClick={handleAdd} key="add">
            新建仓库
          </Button>,
        ]}
        options={{
          reload: () => actionRef.current?.reload(),
          density: false,
          setting: false,
        }}
        scroll={{ x: 'max-content' }}
        pagination={{
          defaultPageSize: 10,
          showSizeChanger: true,
          pageSizeOptions: ['10', '20', '50', '100'],
        }}
      />
      <Modal
        title={editingId ? '编辑仓库' : '新建仓库'}
        open={modalVisible}
        onOk={handleSubmit}
        onCancel={() => { setModalVisible(false); form.resetFields(); }}
        width={520}
      >
        <Form form={form} layout="vertical">
          {isSuperAdmin && !editingId && (
            <Form.Item name="tenant_id" label="所属租户" rules={[{ required: true, message: '请选择租户' }]}>
              <Select
                placeholder="请选择租户"
                options={tenants.map(t => ({ label: t.name, value: t.id }))}
              />
            </Form.Item>
          )}
          <Form.Item name="name" label="仓库名称" rules={[{ required: true, message: '请输入仓库名称' }]}>
            <Input placeholder="请输入仓库名称" />
          </Form.Item>
          <Form.Item name="address" label="地址">
            <Input placeholder="请输入仓库地址" />
          </Form.Item>
          <Form.Item name="description" label="描述">
            <Input.TextArea placeholder="请输入仓库描述" rows={3} />
          </Form.Item>
        </Form>
      </Modal>
    </PageContainer>
  );
}
