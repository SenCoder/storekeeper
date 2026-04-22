package router

import (
	"net/http"
	"storekeeper/backend/internal/config"
	"storekeeper/backend/internal/handler"
	"storekeeper/backend/internal/middleware"

	"github.com/gin-gonic/gin"
)

func Setup(cfg *config.Config) *gin.Engine {
	r := gin.Default()

	// CORS middleware
	r.Use(func(c *gin.Context) {
		c.Writer.Header().Set("Access-Control-Allow-Origin", "*")
		c.Writer.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		c.Writer.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")
		if c.Request.Method == "OPTIONS" {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}
		c.Next()
	})

	authHandler := handler.NewAuthHandler(cfg)
	userHandler := handler.NewUserHandler(cfg)
	tenantHandler := handler.NewTenantHandler(cfg)
	warehouseHandler := handler.NewWarehouseHandler(cfg)
	itemHandler := handler.NewItemHandler(cfg)

	// Public routes
	r.POST("/api/auth/register", authHandler.Register)
	r.POST("/api/auth/login", authHandler.Login)
	r.GET("/api/auth/captcha", authHandler.Captcha)

	// Protected routes
	protected := r.Group("/api", middleware.JWTAuth(cfg))

	protected.PUT("/auth/password", authHandler.ChangePassword)

	// Super admin routes (tenant management)
	superAdmin := protected.Group("/superadmin")
	superAdmin.Use(middleware.RequireSuperAdmin())
	superAdmin.GET("/tenants", tenantHandler.List)
	superAdmin.GET("/tenants/:id", tenantHandler.Get)
	superAdmin.POST("/tenants", tenantHandler.Create)
	superAdmin.PUT("/tenants/:id", tenantHandler.Update)
	superAdmin.DELETE("/tenants/:id", tenantHandler.Delete)

	// Admin routes (tenant-admin can manage users within tenant)
	admin := protected.Group("/admin")
	admin.Use(middleware.RequireAdmin())
	admin.GET("/users", userHandler.List)
	admin.GET("/users/available", userHandler.ListAvailable)
	admin.GET("/users/:id", userHandler.Get)
	admin.POST("/users/assign", userHandler.AddToTenant)
	admin.PUT("/users/:id/role", userHandler.UpdateRole)
	admin.PUT("/users/:id/reset-password", userHandler.ResetPassword)
	admin.PUT("/users/:id/remove", userHandler.RemoveFromTenant)

	// Warehouse management
	protected.GET("/warehouses", warehouseHandler.List)
	protected.GET("/warehouses/:id", warehouseHandler.Get)
	protected.POST("/warehouses", warehouseHandler.Create)
	protected.PUT("/warehouses/:id", warehouseHandler.Update)
	protected.DELETE("/warehouses/:id", warehouseHandler.Delete)

	// Item management
	protected.GET("/items", itemHandler.List)
	protected.GET("/items/:id", itemHandler.Get)
	protected.POST("/items", itemHandler.Create)
	protected.PUT("/items/:id", itemHandler.Update)
	protected.PUT("/items/:id/offshelf", itemHandler.Offshelf)
	protected.PUT("/items/:id/onshelf", itemHandler.Onshelf)

	// Operation logs
	protected.GET("/items/:id/logs", itemHandler.OperationLogs)

	// OSS
	protected.GET("/oss/presigned-url", itemHandler.GetPresignedURL)

	return r
}
