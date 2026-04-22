package model

import "time"

type Tenant struct {
	ID          int64     `gorm:"primaryKey;autoIncrement" json:"id"`
	Name        string    `gorm:"size:100;not null" json:"name"`
	Description string    `gorm:"size:500" json:"description"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

type User struct {
	ID        int64     `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID  int64     `gorm:"index;not null;default:0" json:"tenant_id"`
	Username  string    `gorm:"uniqueIndex:idx_user_tenant;size:50;not null" json:"username"`
	Password  string    `gorm:"size:255;not null" json:"-"`
	Role      string    `gorm:"size:20;default:user" json:"role"` // "superadmin", "tenantadmin", "user"
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type Warehouse struct {
	ID          int64     `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID    int64     `gorm:"index;not null" json:"tenant_id"`
	Name        string    `gorm:"size:100;not null" json:"name"`
	Address     string    `gorm:"size:255" json:"address"`
	Description string    `gorm:"size:500" json:"description"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

type Item struct {
	ID          int64     `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID    int64     `gorm:"index;not null" json:"tenant_id"`
	WarehouseID int64     `gorm:"index;not null" json:"warehouse_id"`
	Name        string    `gorm:"size:100;not null" json:"name"`
	Code        string    `gorm:"size:50" json:"code"`
	Quantity    int       `gorm:"default:0" json:"quantity"`
	Weight      float64   `gorm:"default:0" json:"weight"`
	Length      float64   `gorm:"default:0" json:"length"`
	Width       float64   `gorm:"default:0" json:"width"`
	Height      float64   `gorm:"default:0" json:"height"`
	ImageURLs   string    `gorm:"type:text" json:"image_urls"`
	Attributes  string    `gorm:"type:json" json:"attributes"`
	Status      string    `gorm:"size:20;default:active" json:"status"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

type OperationLog struct {
	ID            int64     `gorm:"primaryKey;autoIncrement" json:"id"`
	ItemID        int64     `gorm:"index;not null" json:"item_id"`
	OperatorID    int64     `gorm:"index;not null" json:"operator_id"`
	OperationType string    `gorm:"size:20;not null" json:"operation_type"`
	FieldChanged  string    `gorm:"size:50" json:"field_changed"`
	OldValue      string    `gorm:"type:text" json:"old_value"`
	NewValue      string    `gorm:"type:text" json:"new_value"`
	Remark        string    `gorm:"size:255" json:"remark"`
	CreatedAt     time.Time `json:"created_at"`
}

type Response struct {
	Code    int         `json:"code"`
	Message string      `json:"message"`
	Data    interface{} `json:"data,omitempty"`
}

type PageResponse struct {
	Total int64       `json:"total"`
	Items interface{} `json:"items"`
}
