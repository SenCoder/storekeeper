import React, { useState } from 'react';
import { PageContainer } from '@ant-design/pro-layout';
import { ProTable } from '@ant-design/pro-components';
import { Button, Form, Input, message, Popconfirm, Space, Table, Select, Modal } from 'antd';
import { PlusOutlined, UserDeleteOutlined } from '@ant-design/icons';
import type { ActionType, ProColumns } from '@ant-design/pro-components';
import {
  getUsers,
  getAvailableUsers,
  assignUserToTenant,
  updateUserRole,
  removeUserFromTenant,
  resetUserPassword,
} from '@/services/api';

const roleLabel: Record<string, string> = {
  superadmin: '超级管理员',
  tenantadmin: '租户管理员',
  user: '普通用户',
};

export default function UsersPage() {
  const actionRef = React.useRef<ActionType>();
  const [addUserVisible, setAddUserVisible] = useState(false);
  const [availableUsers, setAvailableUsers] = useState<API.User[]>([]);
  const [addUserForm] = Form.useForm();
  const [users, setUsers] = useState<API.User[]>([]);
  const [usersLoading, setUsersLoading] = useState(false);

  const loadUsers = async (page = 1, pageSize = 10) => {
    setUsersLoading(true);
    try {
      const res: any = await getUsers(page, pageSize);
      const items = res.data?.items || [];
      setUsers(items);
      return { data: items, total: res.data?.total || 0, success: true };
    } catch {
      message.error('加载用户列表失败');
      return { data: [], total: 0, success: false };
    } finally {
      setUsersLoading(false);
    }
  };

  const handleOpenAddUser = async () => {
    try {
      const res: any = await getAvailableUsers();
      setAvailableUsers(res.data?.items || res.data || []);
      setAddUserVisible(true);
    } catch {
      message.error('加载可用用户失败');
    }
  };

  const handleAddUser = async () => {
    const values = await addUserForm.validateFields();
    try {
      await assignUserToTenant('', values.user_id, values.role);
      message.success('用户已添加');
      setAddUserVisible(false);
      addUserForm.resetFields();
      actionRef.current?.reload();
    } catch (e: any) {
      message.error(e.message || '添加失败');
    }
  };

  const handleRemoveUser = async (userId: number) => {
    try {
      await removeUserFromTenant(userId);
      message.success('用户已移除');
      actionRef.current?.reload();
    } catch {
      message.error('移除失败');
    }
  };

  const handleRoleChange = async (userId: number, newRole: string) => {
    try {
      await updateUserRole(userId, newRole);
      message.success('角色已更新');
      actionRef.current?.reload();
    } catch {
      message.error('更新失败');
    }
  };

  const handleResetPassword = async (userId: number) => {
    try {
      await resetUserPassword(userId);
      message.success('密码已重置为默认密码');
    } catch {
      message.error('重置密码失败');
    }
  };

  const columns: ProColumns<API.User>[] = [
    {
      title: '用户名',
      dataIndex: 'username',
      width: 150,
      ellipsis: true,
    },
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
          disabled={role === 'superadmin'}
          options={[
            { label: '租户管理员', value: 'tenantadmin' },
            { label: '普通用户', value: 'user' },
          ]}
        />
      ),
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
        record.role !== 'superadmin' && (
          <Space size="small">
            <Popconfirm
              title="确认重置密码？"
              description="重置后密码将变为默认密码"
              onConfirm={() => handleResetPassword(record.id)}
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
        )
      ),
    },
  ];

  return (
    <PageContainer>
      <ProTable<API.User>
        actionRef={actionRef}
        columns={columns}
        request={loadUsers}
        rowKey="id"
        search={false}
        options={{
          reload: () => actionRef.current?.reload(),
          density: false,
          setting: false,
        }}
        scroll={{ x: 'max-content' }}
        toolBarRender={() => [
          <Button type="primary" icon={<PlusOutlined />} onClick={handleOpenAddUser} key="add">
            添加用户
          </Button>,
        ]}
        pagination={{
          defaultPageSize: 10,
          showSizeChanger: true,
          pageSizeOptions: ['10', '20', '50'],
        }}
      />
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
              ]}
            />
          </Form.Item>
        </Form>
      </Modal>
    </PageContainer>
  );
}
