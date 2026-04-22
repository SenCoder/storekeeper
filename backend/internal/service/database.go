package service

import (
	"fmt"
	"log"
	"storekeeper/backend/internal/config"
	"storekeeper/backend/internal/model"

	"gorm.io/driver/mysql"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

var DB *gorm.DB

func InitDB(cfg *config.Config) {
	dsn := fmt.Sprintf("%s:%s@tcp(%s:%s)/%s?charset=utf8mb4&parseTime=True&loc=Local",
		cfg.Database.User,
		cfg.Database.Password,
		cfg.Database.Host,
		cfg.Database.Port,
		cfg.Database.DBName,
	)

	var err error
	DB, err = gorm.Open(mysql.Open(dsn), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Info),
	})
	if err != nil {
		log.Fatal("failed to connect database:", err)
	}

	// Step 1: Create tenant table first, without auto-migrating other tables yet
	if err = DB.AutoMigrate(&model.Tenant{}); err != nil {
		log.Fatal("failed to migrate tenant table:", err)
	}

	// Step 2: Create default tenant if not exists
	ensureDefaultTenant()

	// Step 3: Migrate remaining tables (GORM will add new columns automatically)
	if err = DB.AutoMigrate(
		&model.User{},
		&model.Warehouse{},
		&model.Item{},
		&model.OperationLog{},
	); err != nil {
		log.Fatal("failed to migrate database:", err)
	}

	// Step 4: Set tenant_id for existing records that don't have it
	migrateExistingData()

	log.Println("database connected and migrated successfully")
}

func ensureDefaultTenant() {
	var count int64
	DB.Model(&model.Tenant{}).Count(&count)
	if count == 0 {
		defaultTenant := model.Tenant{
			Name:        "默认组织",
			Description: "系统默认租户",
		}
		DB.Create(&defaultTenant)
		log.Println("created default tenant")
	}
}

func migrateExistingData() {
	// Reset users to unassigned tenant (tenant_id = 0)
	DB.Exec("UPDATE users SET tenant_id = 0 WHERE tenant_id = 0 OR tenant_id IS NULL")

	// Migrate warehouses without tenant_id
	DB.Exec("UPDATE warehouses SET tenant_id = (SELECT id FROM tenants LIMIT 1) WHERE tenant_id = 0 OR tenant_id IS NULL")

	// Migrate items without tenant_id
	DB.Exec("UPDATE items SET tenant_id = (SELECT id FROM tenants LIMIT 1) WHERE tenant_id = 0 OR tenant_id IS NULL")

	// Migrate existing admin role to superadmin
	DB.Exec("UPDATE users SET role = 'superadmin' WHERE role = 'admin'")
}
