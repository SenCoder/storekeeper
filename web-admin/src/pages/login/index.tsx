import React, { useEffect, useState } from 'react';
import { Form, Input, Button, Card, message, Tabs } from 'antd';
import { UserOutlined, LockOutlined, ReloadOutlined } from '@ant-design/icons';
import { useNavigate } from 'umi';
import { login, register, getCaptcha } from '@/services/api';

export default function LoginPage() {
  const navigate = useNavigate();
  const [loading, setLoading] = useState(false);
  const [mode, setMode] = useState<'login' | 'register'>('login');
  const [form] = Form.useForm();
  const [captchaQuestion, setCaptchaQuestion] = useState('');
  const [captchaSignature, setCaptchaSignature] = useState('');

  const fetchCaptcha = async () => {
    try {
      const res: any = await getCaptcha();
      setCaptchaQuestion(res.data.question);
      setCaptchaSignature(res.data.signature);
      form.setFieldsValue({ captcha_answer: '' });
    } catch {
      message.error('验证码加载失败');
    }
  };

  useEffect(() => { fetchCaptcha(); }, []);

  const handleSubmit = async (values: { username: string; password: string; captcha_answer: string }) => {
    setLoading(true);
    try {
      if (mode === 'login') {
        const res: any = await login(
          values.username, values.password,
          captchaQuestion, values.captcha_answer, captchaSignature,
        );
        if (res.data?.token) {
          localStorage.setItem('token', res.data.token);
          localStorage.setItem('role', res.data.role);
          localStorage.setItem('tenant_id', String(res.data.tenant_id));
          localStorage.setItem('tenant_name', res.data.tenant_name || '');
          localStorage.setItem('username', res.data.username);
          message.success('登录成功');
          window.location.href = '/warehouses';
        }
      } else {
        await register(
          values.username, values.password,
          captchaQuestion, values.captcha_answer, captchaSignature,
        );
        message.success('注册成功，请登录');
        setMode('login');
        fetchCaptcha();
      }
    } catch (e: any) {
      message.error(e.message || '操作失败');
      if (e.message?.includes('验证码')) {
        fetchCaptcha();
      }
    } finally {
      setLoading(false);
    }
  };

  const tabItems = [
    { key: 'login', label: '登录' },
    { key: 'register', label: '注册' },
  ];

  return (
    <div style={{
      display: 'flex',
      justifyContent: 'center',
      alignItems: 'center',
      minHeight: '100vh',
      background: 'linear-gradient(135deg, #667eea 0%, #764ba2 100%)',
    }}>
      <Card
        style={{ width: 420, boxShadow: '0 8px 24px rgba(0,0,0,0.15)' }}
        bodyStyle={{ padding: '32px' }}
      >
        <div style={{ textAlign: 'center', marginBottom: 24 }}>
          <h2 style={{ margin: 0, fontSize: 28 }}>Storekeeper</h2>
          <p style={{ margin: '8px 0 0', color: '#999', fontSize: 14 }}>仓库物品管理系统</p>
        </div>
        <Tabs activeKey={mode} onChange={(k) => { setMode(k as 'login' | 'register'); fetchCaptcha(); }} centered items={tabItems} />
        <Form form={form} onFinish={handleSubmit} size="large">
          <Form.Item name="username" rules={[{ required: true, message: '请输入用户名' }]}>
            <Input prefix={<UserOutlined />} placeholder="用户名" />
          </Form.Item>
          <Form.Item name="password" rules={[{ required: true, message: '请输入密码' }]}>
            <Input.Password prefix={<LockOutlined />} placeholder="密码" />
          </Form.Item>
          <div style={{ marginBottom: 16 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
              <span style={{
                fontSize: 18,
                fontWeight: 600,
                fontFamily: 'monospace',
                letterSpacing: 2,
                userSelect: 'none',
                background: '#f5f5f5',
                padding: '8px 16px',
                borderRadius: 4,
                minWidth: 100,
                textAlign: 'center',
              }}>
                {captchaQuestion}
              </span>
              <Button icon={<ReloadOutlined />} onClick={fetchCaptcha} size="small" />
              <Form.Item name="captcha_answer" noStyle rules={[{ required: true, message: '请输入答案' }]}>
                <Input placeholder="答案" style={{ width: 100 }} />
              </Form.Item>
            </div>
          </div>
          <Form.Item>
            <Button type="primary" htmlType="submit" loading={loading} block>
              {mode === 'login' ? '登 录' : '注 册'}
            </Button>
          </Form.Item>
        </Form>
      </Card>
    </div>
  );
}
