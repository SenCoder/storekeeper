import React, { useState } from 'react';
import { PageContainer } from '@ant-design/pro-layout';
import { ProTable } from '@ant-design/pro-components';
import { Button, Modal, Form, Input, message, Popconfirm, Space, Table, Tag, Drawer, Select } from 'antd';
import { PlusOutlined, EditOutlined, DeleteOutlined, LockOutlined, UserAddOutlined, UserDeleteOutlined } from '@ant-design/icons';
import type { ActionType, ProColumns } from '@ant-design/pro-components';
import {
  getTenants,
  createTenant,
  updateTenant,
  deleteTenant,
  getUsers,
  resetUserPassword,
  getAvailableUsers,
  assignUserToTenant,
  updateUserRole,
  removeUserFromTenant,
} from '@/services/api';

const roleMap: Record<string, string> = {
  superadmin: '超级管理员',
  tenantadmin: '租户管理员',
  user: '普通用户',
};

const roleTag: Record<string, string> = {
  superadmin: 'gold',
  tenantadmin: 'blue',
  user: 'default',
};

export default function TenantsPage() {
  const actionRef = React.useRef<ActionType>();
  const [modalVisible, setModalVisible] = useState(false);
  const [editingId, setEditingId] = useState<number>();
  const [form] = Form.useForm();
  const [userDrawerOpen, setUserDrawerOpen] = useState(false);
  const [currentTenant, setCurrentTenant] = useState<API.Tenant>();
  const [users, setUsers] = useState<API.User[]>([]);
  const [usersLoading, setUsersLoading] = useState(false);
  const [addUserVisible, setAddUserVisible] = useState(false);
  const [availableUsers, setAvailableUsers] = useState<API.User[]>([]);
  const [addUserForm] = Form.useForm();

  const handleViewUsers = async (tenant: API.Tenant) => {
    setCurrentTenant(tenant);
    setUserDrawerOpen(true);
    setUsersLoading(true);
    try {
      const res: any = await getUsers(1, 100, String(tenant.id));
      setUsers(res.data?.items || []);
    } catch {
      message.error('加载用户列表失败');
      setUsers([]);
    } finally {
      setUsersLoading(false);
    }
  };

  const columns: ProColumns<API.Tenant>[] = [
    {
      title: '租户名称',
      dataIndex: 'name',
      width: 200,
      ellipsis: true,
      render: (dom, record) => (
        <a style={{ fontSize: 15 }} onClick={() => handleViewUsers(record)}>
          {dom}
        </a>
      ),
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
      width: 160,
      render: (_, record) => (
        <Space>
          <Button
            type="link"
            size="small"
            icon={<EditOutlined />}
            onClick={() => handleEdit(record)}
          >
            编辑
          </Button>
          <Popconfirm
            title="确认删除此租户？"
            description="租户下有用户或仓库时将无法删除"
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

  const handleEdit = (record: API.Tenant) => {
    setEditingId(record.id);
    form.setFieldsValue({ name: record.name, description: record.description });
    setModalVisible(true);
  };

  const handleAddUser = async () => {
    if (!currentTenant) return;
    const values = await addUserForm.validateFields();
    try {
      await assignUserToTenant(String(currentTenant.id), values.user_id, values.role);
      message.success('用户已添加');
      setAddUserVisible(false);
      addUserForm.resetFields();
      // Refresh user list
      const res: any = await getUsers(1, 100, String(currentTenant.id));
      setUsers(res.data?.items || []);
    } catch (e: any) {
      message.error(e.message || '添加失败');
    }
  };

  const handleOpenAddUser = async () => {
    if (!currentTenant) return;
    try {
      const res: any = await getAvailableUsers(String(currentTenant.id));
      setAvailableUsers(res.data?.items || res.data || []);
      setAddUserVisible(true);
    } catch {
      message.error('加载可用用户失败');
    }
  };

  const handleRoleChange = async (userId: number, newRole: string) => {
    try {
      await updateUserRole(userId, newRole);
      message.success('角色已更新');
      setUsers(users.map(u => u.id === userId ? { ...u, role: newRole } : u));
    } catch {
      message.error('更新失败');
    }
  };

  const handleRemoveUser = async (userId: number) => {
    try {
      await removeUserFromTenant(userId);
      message.success('用户已移除');
      setUsers(users.filter(u => u.id !== userId));
    } catch {
      message.error('移除失败');
    }
  };

  const handleDelete = async (id: number) => {
    try {
      await deleteTenant(id);
      message.success('删除成功');
      actionRef.current?.reload();
      window.dispatchEvent(new CustomEvent('tenantsChanged'));
    } catch (e: any) {
      message.error(e.message || '删除失败');
    }
  };

  const handleSubmit = async () => {
    const values = await form.validateFields();
    try {
      if (editingId) {
        await updateTenant(editingId, values);
        message.success('更新成功');
      } else {
        await createTenant(values);
        message.success('创建成功');
      }
      setModalVisible(false);
      form.resetFields();
      actionRef.current?.reload();
      window.dispatchEvent(new CustomEvent('tenantsChanged'));
    } catch {
      message.error('操作失败');
    }
  };

  const handleAdd = () => {
    setEditingId(undefined);
    form.resetFields();
    setModalVisible(true);
  };

  return (
    <PageContainer>
      <ProTable<API.Tenant>
        actionRef={actionRef}
        columns={columns}
        request={async (params) => {
          const res: any = await getTenants(params.current, params.pageSize);
          return { data: res.data?.items || [], total: res.data?.total || 0 };
        }}
        rowKey="id"
        search={false}
        dateFormatter="string"
        toolBarRender={() => [
          <Button type="primary" icon={<PlusOutlined />} onClick={handleAdd} key="add">
            新建租户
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
        title={editingId ? '编辑租户' : '新建租户'}
        open={modalVisible}
        onOk={handleSubmit}
        onCancel={() => { setModalVisible(false); form.resetFields(); }}
        width={520}
      >
        <Form form={form} layout="vertical">
          <Form.Item name="name" label="租户名称" rules={[{ required: true, message: '请输入租户名称' }]}>
            <Input placeholder="请输入租户名称" />
          </Form.Item>
          <Form.Item name="description" label="描述">
            <Input.TextArea placeholder="请输入组织描述" rows={3} />
          </Form.Item>
        </Form>
      </Modal>
      <Drawer
        title={`用户列表 - ${currentTenant?.name}`}
        open={userDrawerOpen}
        onClose={() => setUserDrawerOpen(false)}
        width={700}
        extra={
          <Button type="primary" icon={<UserAddOutlined />} onClick={handleOpenAddUser}>
            添加用户
          </Button>
        }
      >
        <Table<API.User>
          loading={usersLoading}
          dataSource={users}
          rowKey="id"
          pagination={false}
          size="small"
          columns={[
            { title: '用户名', dataIndex: 'username', width: 120, ellipsis: true },
            {
              title: '角色',
              dataIndex: 'role',
              width: 140,
              render: (role: string, record: API.User) => (
                <Select
                  size="small"
                  value={role}
                  style={{ width: 110 }}
                  onChange={(val) => handleRoleChange(record.id, val)}
                  options={[
                    { label: '租户管理员', value: 'tenantadmin' },
                    { label: '普通用户', value: 'user' },
                    { label: '超级管理员', value: 'superadmin', disabled: true },
                  ]}
                />
              ),
            },
            {
              title: '创建时间',
              dataIndex: 'created_at',
              width: 180,
              render: (text: string) => {
                if (!text) return '-';
                const d = new Date(text);
                const pad = (n: number) => String(n).padStart(2, '0');
                return `${d.getFullYear()}-${pad(d.getMonth()+1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
              },
            },
            {
              title: '操作',
              width: 150,
              render: (_, record) => (
                <Space>
                  <Popconfirm
                    title="确认重置密码？"
                    description="重置后密码将变为初始默认密码"
                    onConfirm={async () => {
                      try {
                        await resetUserPassword(record.id);
                        message.success('密码已重置');
                      } catch {
                        message.error('重置密码失败');
                      }
                    }}
                  >
                    <Button type="link" size="small">
                      重置密码
                    </Button>
                  </Popconfirm>
                  <Popconfirm
                    title="确认移除此用户？"
                    description="移除后用户将不再属于当前租户"
                    onConfirm={() => handleRemoveUser(record.id)}
                  >
                    <Button type="link" size="small" danger icon={<UserDeleteOutlined />}>
                      移除
                    </Button>
                  </Popconfirm>
                </Space>
              ),
            },
          ]}
        />
      </Drawer>
      <Modal
        title="添加用户"
        open={addUserVisible}
        onOk={handleAddUser}
        onCancel={() => { setAddUserVisible(false); addUserForm.resetFields(); }}
        width={400}
      >
        <Form form={addUserForm} layout="vertical">
          <Form.Item name="user_id" label="选择用户" rules={[{ required: true, message: '请选择用户' }]}>
            <Select
              placeholder="请选择系统中已有的用户"
              options={availableUsers.map(u => ({ label: u.username, value: u.id }))}
              showSearch
              optionFilterProp="label"
            />
          </Form.Item>
          <Form.Item name="role" label="角色" initialValue="user" rules={[{ required: true, message: '请选择角色' }]}>
            <Select
              options={[
                { label: '租户管理员', value: 'tenantadmin' },
                { label: '普通用户', value: 'user' },
                { label: '超级管理员', value: 'superadmin', disabled: true },
              ]}
            />
          </Form.Item>
        </Form>
      </Modal>
    </PageContainer>
  );
}
