import React from 'react';
import { PageContainer } from '@ant-design/pro-layout';
import { Form, Input, Button, Card, message, Tabs, Descriptions } from 'antd';
import { LockOutlined, UserOutlined, TeamOutlined } from '@ant-design/icons';
import { changePassword } from '@/services/api';

export default function ProfilePage() {
  const [form] = Form.useForm();
  const [loading, setLoading] = React.useState(false);

  const handleSubmit = async (values: { oldPassword: string; newPassword: string; confirmPassword: string }) => {
    if (values.newPassword !== values.confirmPassword) {
      message.error('两次输入的新密码不一致');
      return;
    }
    setLoading(true);
    try {
      await changePassword(values.oldPassword, values.newPassword);
      message.success('密码修改成功，请重新登录');
      form.resetFields();
      setTimeout(() => {
        localStorage.removeItem('token');
        localStorage.removeItem('role');
        localStorage.removeItem('user_id');
        localStorage.removeItem('tenant_id');
        window.location.href = '/login';
      }, 1500);
    } catch (e: any) {
      message.error(e.message || '修改失败');
    } finally {
      setLoading(false);
    }
  };

  const roleMap: Record<string, string> = {
    superadmin: '超级管理员',
    tenantadmin: '租户管理员',
    user: '普通用户',
  };

  return (
    <PageContainer>
      <Card style={{ maxWidth: 640 }}>
        <Tabs
          defaultActiveKey="info"
          items={[
            {
              key: 'info',
              label: '用户信息',
              children: (
                <Descriptions column={1} size="small" style={{ marginTop: 8 }}>
                  <Descriptions.Item label="用户名">
                    <strong>{localStorage.getItem('username') || '-'}</strong>
                  </Descriptions.Item>
                  <Descriptions.Item label="角色">
                    <strong>{roleMap[localStorage.getItem('role') || ''] || '未知'}</strong>
                  </Descriptions.Item>
                  <Descriptions.Item label="租户">
                    <strong>{localStorage.getItem('tenant_name') || '无'}</strong>
                    <span style={{ color: '#999', marginLeft: 8, fontSize: 12 }}>
                      (ID: {localStorage.getItem('tenant_id') || '-'})
                    </span>
                  </Descriptions.Item>
                </Descriptions>
              ),
            },
            {
              key: 'password',
              label: '修改密码',
              children: (
                <Form form={form} onFinish={handleSubmit} layout="vertical" style={{ maxWidth: 400, marginTop: 8 }}>
                  <Form.Item name="oldPassword" label="当前密码" rules={[{ required: true, message: '请输入当前密码' }]}>
                    <Input.Password prefix={<LockOutlined />} placeholder="请输入当前密码" />
                  </Form.Item>
                  <Form.Item
                    name="newPassword"
                    label="新密码"
                    rules={[
                      { required: true, message: '请输入新密码' },
                      { min: 6, message: '密码长度不能少于 6 位' },
                    ]}
                  >
                    <Input.Password prefix={<LockOutlined />} placeholder="请输入新密码" />
                  </Form.Item>
                  <Form.Item
                    name="confirmPassword"
                    label="确认新密码"
                    rules={[
                      { required: true, message: '请再次输入新密码' },
                    ]}
                  >
                    <Input.Password prefix={<LockOutlined />} placeholder="请再次输入新密码" />
                  </Form.Item>
                  <Form.Item>
                    <Button type="primary" htmlType="submit" loading={loading} block>
                      确认修改
                    </Button>
                  </Form.Item>
                </Form>
              ),
            },
          ]}
        />
      </Card>
    </PageContainer>
  );
}
