import React, { useState, useEffect } from 'react';
import { PageContainer } from '@ant-design/pro-layout';
import { ProTable } from '@ant-design/pro-components';
import { Button, Modal, Form, Input, InputNumber, message, Popconfirm, Tag, Drawer, Descriptions, Timeline, Image, Space, Select, Typography } from 'antd';
import { PlusOutlined, EditOutlined, CloudDownloadOutlined, MinusCircleOutlined, QrcodeOutlined } from '@ant-design/icons';
import { QRCodeSVG } from 'qrcode.react';
import type { ActionType, ProColumns } from '@ant-design/pro-components';
import {
  getItems,
  getItem,
  createItem,
  updateItem,
  offshelfItem,
  onshelfItem,
  getOperationLogs,
  getWarehouses,
} from '@/services/api';

export default function ItemsPage() {
  const actionRef = React.useRef<ActionType>();
  const [modalVisible, setModalVisible] = useState(false);
  const [editingId, setEditingId] = useState<number>();
  const [form] = Form.useForm();
  const [detailOpen, setDetailOpen] = useState(false);
  const [currentItem, setCurrentItem] = useState<API.Item>();
  const [logs, setLogs] = useState<API.OperationLog[]>([]);
  const [warehouses, setWarehouses] = useState<API.Warehouse[]>([]);
  const [attributes, setAttributes] = useState<Array<{ key: string; value: string }>>([]);
  const [detailMode, setDetailMode] = useState<'view' | 'edit'>('view');
  const [qrOpen, setQrOpen] = useState(false);

  useEffect(() => {
    loadWarehouses();
  }, []);

  const loadWarehouses = async () => {
    try {
      const res: any = await getWarehouses({ page_size: 100 });
      setWarehouses(res.data?.items || []);
    } catch {
      message.error('加载仓库列表失败');
    }
  };

  const columns: ProColumns<API.Item>[] = [
    {
      title: '物品名称',
      dataIndex: 'name',
      width: 180,
      ellipsis: true,
      render: (dom, record) => (
        <a style={{ fontSize: 15 }} onClick={() => handleViewDetail(record.id)}>
          {dom}
        </a>
      ),
    },
    {
      title: '编码',
      dataIndex: 'code',
      width: 140,
      ellipsis: true,
    },
    {
      title: '数量',
      dataIndex: 'quantity',
      width: 80,
      search: false,
    },
    {
      title: '重量(kg)',
      dataIndex: 'weight',
      width: 100,
      search: false,
    },
    {
      title: '仓库',
      dataIndex: 'warehouse_id',
      width: 140,
      ellipsis: true,
      render: (_, record) => record.warehouse?.name || '-',
      valueType: 'select',
      fieldProps: {
        options: warehouses.map(w => ({ label: w.name, value: w.id })),
        placeholder: '请选择仓库',
      },
    },
    {
      title: '状态',
      dataIndex: 'status',
      width: 100,
      valueEnum: {
        active: { text: '在架', status: 'Success' },
        offshelf: { text: '已下架', status: 'Default' },
      },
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
      width: 200,
      fixed: 'right',
      render: (_, record) => (
        <Space size="small">
          <Button type="link" size="small" icon={<EditOutlined />} onClick={() => handleEdit(record)}>
            编辑
          </Button>
          {record.status === 'active' ? (
            <Popconfirm title="确认下架？" onConfirm={() => handleOffshelf(record.id)}>
              <Button type="link" size="small" icon={<CloudDownloadOutlined />}>
                下架
              </Button>
            </Popconfirm>
          ) : (
            <Button type="link" size="small" onClick={() => handleOnshelf(record.id)}>
              上架
            </Button>
          )}
        </Space>
      ),
    },
  ];

  const handleViewDetail = async (id: number) => {
    try {
      const res: any = await getItem(id);
      setCurrentItem(res.data);
      const logsRes: any = await getOperationLogs(id);
      setLogs(logsRes.data?.items || []);
      setDetailMode('view');
      setDetailOpen(true);
    } catch {
      message.error('获取详情失败');
    }
  };

  const handleEdit = async (record: API.Item) => {
    // If item data is already loaded, use it; otherwise fetch fresh
    setEditingId(record.id);
    form.resetFields();
    const attrs: Array<{ key: string; value: string }> = [];
    if (record.attributes) {
      try {
        const parsed = JSON.parse(record.attributes);
        for (const a of parsed) {
          attrs.push({ key: Object.keys(a)[0], value: Object.values(a)[0] });
        }
      } catch { /* ignore */ }
    }
    setAttributes(attrs);
    form.setFieldsValue({
      warehouse_id: record.warehouse_id,
      name: record.name,
      code: record.code,
      quantity: record.quantity,
      weight: record.weight,
      length: record.length,
      width: record.width,
      height: record.height,
      image_urls: record.image_urls,
    });
    setCurrentItem(record);
    setDetailMode('edit');
    setDetailOpen(true);
  };

  const handleOffshelf = async (id: number) => {
    try {
      await offshelfItem(id);
      message.success('已下架');
      actionRef.current?.reload();
      if (detailOpen && currentItem?.id === id) {
        handleViewDetail(id);
      }
    } catch {
      message.error('下架失败');
    }
  };

  const handleOnshelf = async (id: number) => {
    try {
      await onshelfItem(id);
      message.success('已上架');
      actionRef.current?.reload();
      if (detailOpen && currentItem?.id === id) {
        handleViewDetail(id);
      }
    } catch {
      message.error('上架失败');
    }
  };

  const handleSubmit = async () => {
    const values = await form.validateFields();
    try {
      const validAttrs = attributes.filter(a => a.key && a.value);
      if (validAttrs.length > 0) {
        values.attributes = JSON.stringify(validAttrs.map(a => ({ [a.key]: a.value })));
      }
      if (editingId) {
        await updateItem(editingId, values);
        message.success('更新成功');
      } else {
        await createItem(values);
        message.success('创建成功');
      }
      setModalVisible(false);
      form.resetFields();
      setAttributes([]);
      actionRef.current?.reload();
    } catch {
      message.error('操作失败');
    }
  };

  const handleSave = async () => {
    const values = await form.validateFields();
    try {
      const validAttrs = attributes.filter(a => a.key && a.value);
      if (validAttrs.length > 0) {
        values.attributes = JSON.stringify(validAttrs.map(a => ({ [a.key]: a.value })));
      }
      await updateItem(editingId!, values);
      message.success('更新成功');
      setDetailOpen(false);
      setDetailMode('view');
      form.resetFields();
      setAttributes([]);
      actionRef.current?.reload();
    } catch {
      message.error('更新失败');
    }
  };

  const { Link } = Typography;

  const handleAdd = async () => {
    setEditingId(undefined);
    form.resetFields();
    setAttributes([]);
    await loadWarehouses();
    setModalVisible(true);
  };

  const goToWarehouses = () => {
    window.location.href = '/warehouses';
  };

  const warehouseOptions = warehouses.length > 0
    ? warehouses.map(w => ({ label: w.name, value: w.id }))
    : [{ label: <div style={{ color: '#999', fontSize: 13, textAlign: 'center', padding: '12px 0' }}>暂无仓库，<Link onClick={goToWarehouses}>去创建仓库 →</Link></div>, value: 0, disabled: true }];

  const opTypeMap: Record<string, string> = {
    create: '创建',
    update: '修改',
    offshelf: '下架',
    delete: '删除',
  };

  return (
    <PageContainer>
      <ProTable<API.Item>
        actionRef={actionRef}
        columns={columns}
        request={async (params) => {
          const res: any = await getItems({
            page: params.current,
            page_size: params.pageSize,
            ...(params.name && { name: params.name }),
            ...(params.code && { code: params.code }),
            ...(params.status && { status: params.status }),
            ...(params.warehouse_id && { warehouse_id: String(params.warehouse_id) }),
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
            新建物品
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
        title="新建物品"
        open={modalVisible}
        onOk={handleSubmit}
        onCancel={() => { setModalVisible(false); form.resetFields(); setAttributes([]); }}
        width={720}
      >
        <Form form={form} layout="vertical">
          <Form.Item name="warehouse_id" label="所属仓库" rules={[{ required: true, message: '请选择仓库' }]}>
            <Select
              placeholder="请选择仓库"
              options={warehouseOptions}
            />
          </Form.Item>

          {/* Basic Info */}
          <div style={{ fontWeight: 600, marginBottom: 8, fontSize: 15, color: '#333' }}>基本信息</div>
          <div style={{ display: 'flex', gap: 16, marginBottom: 0 }}>
            <Form.Item name="name" label="物品名称" rules={[{ required: true, message: '请输入物品名称' }]} style={{ flex: 1, marginBottom: 16 }}>
              <Input placeholder="请输入物品名称" />
            </Form.Item>
            <Form.Item name="code" label="编码" style={{ flex: 1, marginBottom: 16 }}>
              <Input placeholder="请输入物品编码" />
            </Form.Item>
          </div>
          <div style={{ display: 'flex', gap: 16, marginBottom: 0 }}>
            <Form.Item name="quantity" label="数量" style={{ flex: 1, marginBottom: 16 }}>
              <InputNumber min={0} style={{ width: '100%' }} placeholder="请输入数量" />
            </Form.Item>
            <Form.Item name="weight" label="重量(kg)" style={{ flex: 1, marginBottom: 16 }}>
              <InputNumber min={0} style={{ width: '100%' }} placeholder="请输入重量" />
            </Form.Item>
          </div>
          <Form.Item label="尺寸(cm)" style={{ marginBottom: 16 }}>
            <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
              <span style={{ color: '#666', fontSize: 13 }}>长</span>
              <Form.Item name="length" noStyle><InputNumber placeholder="长" style={{ width: '100%' }} /></Form.Item>
              <span style={{ color: '#666', fontSize: 13 }}>宽</span>
              <Form.Item name="width" noStyle><InputNumber placeholder="宽" style={{ width: '100%' }} /></Form.Item>
              <span style={{ color: '#666', fontSize: 13 }}>高</span>
              <Form.Item name="height" noStyle><InputNumber placeholder="高" style={{ width: '100%' }} /></Form.Item>
            </div>
          </Form.Item>

          {/* Images */}
          <div style={{ fontWeight: 600, marginBottom: 8, fontSize: 15, color: '#333' }}>图片</div>
          <Form.Item name="image_urls" label="图片URL" extra="多个URL用逗号分隔">
            <Input.TextArea placeholder="https://example.com/image1.jpg, https://example.com/image2.jpg" rows={2} />
          </Form.Item>

          {/* Custom Attributes */}
          <div style={{ fontWeight: 600, marginBottom: 8, fontSize: 15, color: '#333' }}>自定义属性</div>
          {attributes.map((attr, index) => (
            <Space key={index} style={{ display: 'flex', marginBottom: 8 }} align="start">
              <Input
                value={attr.key}
                placeholder="属性名（如：保质期）"
                style={{ width: 160 }}
                onChange={(e) => {
                  const next = [...attributes];
                  next[index].key = e.target.value;
                  setAttributes(next);
                }}
              />
              <Input
                value={attr.value}
                placeholder="属性值"
                style={{ width: 200 }}
                onChange={(e) => {
                  const next = [...attributes];
                  next[index].value = e.target.value;
                  setAttributes(next);
                }}
              />
              <MinusCircleOutlined onClick={() => setAttributes(attributes.filter((_, i) => i !== index))} />
            </Space>
          ))}
          <Button type="dashed" block icon={<PlusOutlined />} style={{ marginBottom: 16 }}
            onClick={() => setAttributes([...attributes, { key: '', value: '' }])}
          >
            添加属性
          </Button>
        </Form>
      </Modal>
      <Drawer
        title={detailMode === 'edit' ? '编辑物品' : '物品详情'}
        width={640}
        open={detailOpen}
        onClose={() => { setDetailOpen(false); setDetailMode('view'); form.resetFields(); setAttributes([]); }}
        extra={detailMode === 'edit' ? (
          <Space>
            <Button onClick={() => { setDetailMode('view'); setAttributes([]); form.resetFields(); }}>取消</Button>
            <Button type="primary" onClick={handleSave}>保存</Button>
          </Space>
        ) : (
          <Space>
            <Button icon={<QrcodeOutlined />} onClick={() => setQrOpen(true)}>
              二维码
            </Button>
            <Button type="primary" icon={<EditOutlined />} onClick={() => {
              const attrs: Array<{ key: string; value: string }> = [];
              if (currentItem?.attributes) {
                try {
                  const parsed = JSON.parse(currentItem.attributes);
                  for (const a of parsed) {
                    attrs.push({ key: Object.keys(a)[0], value: Object.values(a)[0] });
                  }
                } catch { /* ignore */ }
              }
              setAttributes(attrs);
              form.setFieldsValue({
                warehouse_id: currentItem?.warehouse_id,
                name: currentItem?.name,
                code: currentItem?.code,
                quantity: currentItem?.quantity,
                weight: currentItem?.weight,
                length: currentItem?.length,
                width: currentItem?.width,
                height: currentItem?.height,
                image_urls: currentItem?.image_urls,
              });
              setDetailMode('edit');
            }}>
              编辑
            </Button>
          </Space>
        )}
      >
        {currentItem && detailMode === 'view' && (
          <>
            <Descriptions column={2} bordered size="small">
              <Descriptions.Item label="名称" span={2}>{currentItem.name}</Descriptions.Item>
              <Descriptions.Item label="编码">{currentItem.code || '-'}</Descriptions.Item>
              <Descriptions.Item label="状态">
                <Tag color={currentItem.status === 'active' ? 'green' : 'default'}>
                  {currentItem.status === 'active' ? '在架' : '已下架'}
                </Tag>
              </Descriptions.Item>
              <Descriptions.Item label="数量">{currentItem.quantity}</Descriptions.Item>
              <Descriptions.Item label="重量">{currentItem.weight} kg</Descriptions.Item>
              <Descriptions.Item label="长">{currentItem.length} cm</Descriptions.Item>
              <Descriptions.Item label="宽">{currentItem.width} cm</Descriptions.Item>
              <Descriptions.Item label="高">{currentItem.height} cm</Descriptions.Item>
            </Descriptions>
            {(() => {
              try {
                const attrs = currentItem.attributes ? JSON.parse(currentItem.attributes) : [];
                if (attrs.length === 0) return null;
                return (
                  <div style={{ marginTop: 16 }}>
                    <div style={{ fontWeight: 500, marginBottom: 8 }}>自定义属性</div>
                    <Descriptions column={2} bordered size="small">
                      {attrs.map((attr: Record<string, string>, i: number) => (
                        <Descriptions.Item key={i} label={Object.keys(attr)[0]}>
                          {Object.values(attr)[0]}
                        </Descriptions.Item>
                      ))}
                    </Descriptions>
                  </div>
                );
              } catch {
                return null;
              }
            })()}
            {currentItem.image_urls && (
              <div style={{ marginTop: 16 }}>
                <div style={{ fontWeight: 500, marginBottom: 8 }}>样例图片</div>
                <Image.PreviewGroup>
                  {currentItem.image_urls.split(',').filter(Boolean).map((url, i) => (
                    <Image
                      key={i}
                      src={url.trim()}
                      width={100}
                      height={100}
                      style={{ objectFit: 'cover', marginRight: 8, borderRadius: 4 }}
                    />
                  ))}
                </Image.PreviewGroup>
              </div>
            )}
            <div style={{ marginTop: 24 }}>
              <div style={{ fontWeight: 500, marginBottom: 12 }}>操作日志</div>
              {logs.length === 0 ? (
                <div style={{ color: '#999', fontSize: 14 }}>暂无操作记录</div>
              ) : (
                <Timeline mode="left">
                  {logs.map((log) => (
                    <Timeline.Item key={log.id} label={new Date(log.created_at).toLocaleString()}>
                      <div style={{ fontWeight: 500 }}>{opTypeMap[log.operation_type] || log.operation_type}</div>
                      {log.field_changed && (
                        <div style={{ color: '#888', fontSize: 12, marginTop: 4 }}>
                          字段: {log.field_changed} | <s>{log.old_value}</s> → {log.new_value}
                        </div>
                      )}
                    </Timeline.Item>
                  ))}
                </Timeline>
              )}
            </div>
          </>
        )}
        {detailMode === 'edit' && (
          <Form form={form} layout="vertical">
            <Form.Item name="warehouse_id" label="所属仓库" rules={[{ required: true, message: '请选择仓库' }]}>
              <Select
                placeholder="请选择仓库"
                options={warehouseOptions}
              />
            </Form.Item>

            <div style={{ fontWeight: 600, marginBottom: 8, fontSize: 15, color: '#333' }}>基本信息</div>
            <div style={{ display: 'flex', gap: 16, marginBottom: 0 }}>
              <Form.Item name="name" label="物品名称" rules={[{ required: true, message: '请输入物品名称' }]} style={{ flex: 1, marginBottom: 16 }}>
                <Input placeholder="请输入物品名称" />
              </Form.Item>
              <Form.Item name="code" label="编码" style={{ flex: 1, marginBottom: 16 }}>
                <Input placeholder="请输入物品编码" />
              </Form.Item>
            </div>
            <div style={{ display: 'flex', gap: 16, marginBottom: 0 }}>
              <Form.Item name="quantity" label="数量" style={{ flex: 1, marginBottom: 16 }}>
                <InputNumber min={0} style={{ width: '100%' }} placeholder="请输入数量" />
              </Form.Item>
              <Form.Item name="weight" label="重量(kg)" style={{ flex: 1, marginBottom: 16 }}>
                <InputNumber min={0} style={{ width: '100%' }} placeholder="请输入重量" />
              </Form.Item>
            </div>
            <Form.Item label="尺寸(cm)" style={{ marginBottom: 16 }}>
              <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                <span style={{ color: '#666', fontSize: 13 }}>长</span>
                <Form.Item name="length" noStyle><InputNumber placeholder="长" style={{ width: '100%' }} /></Form.Item>
                <span style={{ color: '#666', fontSize: 13 }}>宽</span>
                <Form.Item name="width" noStyle><InputNumber placeholder="宽" style={{ width: '100%' }} /></Form.Item>
                <span style={{ color: '#666', fontSize: 13 }}>高</span>
                <Form.Item name="height" noStyle><InputNumber placeholder="高" style={{ width: '100%' }} /></Form.Item>
              </div>
            </Form.Item>

            <div style={{ fontWeight: 600, marginBottom: 8, fontSize: 15, color: '#333' }}>图片</div>
            <Form.Item name="image_urls" label="图片URL" extra="多个URL用逗号分隔">
              <Input.TextArea placeholder="https://example.com/image1.jpg, https://example.com/image2.jpg" rows={2} />
            </Form.Item>

            <div style={{ fontWeight: 600, marginBottom: 8, fontSize: 15, color: '#333' }}>自定义属性</div>
            {attributes.map((attr, index) => (
              <Space key={index} style={{ display: 'flex', marginBottom: 8 }} align="start">
                <Input
                  value={attr.key}
                  placeholder="属性名（如：保质期）"
                  style={{ width: 160 }}
                  onChange={(e) => {
                    const next = [...attributes];
                    next[index].key = e.target.value;
                    setAttributes(next);
                  }}
                />
                <Input
                  value={attr.value}
                  placeholder="属性值"
                  style={{ width: 200 }}
                  onChange={(e) => {
                    const next = [...attributes];
                    next[index].value = e.target.value;
                    setAttributes(next);
                  }}
                />
                <MinusCircleOutlined onClick={() => setAttributes(attributes.filter((_, i) => i !== index))} />
              </Space>
            ))}
            <Button type="dashed" block icon={<PlusOutlined />} style={{ marginBottom: 16 }}
              onClick={() => setAttributes([...attributes, { key: '', value: '' }])}
            >
              添加属性
            </Button>
          </Form>
        )}
      </Drawer>

      {/* QR Code Modal */}
      <Modal
        title="物品二维码"
        open={qrOpen}
        onCancel={() => setQrOpen(false)}
        footer={null}
        width={360}
      >
        {currentItem && (
          <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', padding: '20px 0' }}>
            <QRCodeSVG
              value={JSON.stringify({
                type: 'storekeeper_item',
                id: currentItem.id,
                name: currentItem.name,
                code: currentItem.code || '',
                quantity: currentItem.quantity,
                status: currentItem.status,
              })}
              size={240}
              bgColor="#ffffff"
              fgColor="#1677ff"
              level="M"
            />
            <div style={{ marginTop: 16, color: '#666', fontSize: 14, textAlign: 'center' }}>
              {currentItem.name}
            </div>
            <div style={{ marginTop: 4, color: '#999', fontSize: 12 }}>
              扫码查看物品详情
            </div>
          </div>
        )}
      </Modal>
    </PageContainer>
  );
}
