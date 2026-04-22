package handler

import (
	"net/http"
	"strconv"

	"storekeeper/backend/internal/config"
	"storekeeper/backend/internal/model"
	"storekeeper/backend/internal/service"

	"github.com/gin-gonic/gin"
)

type WarehouseHandler struct {
	cfg *config.Config
}

func NewWarehouseHandler(cfg *config.Config) *WarehouseHandler {
	return &WarehouseHandler{cfg: cfg}
}

type CreateWarehouseRequest struct {
	Name        string `json:"name" binding:"required,max=100"`
	Address     string `json:"address" binding:"max=255"`
	Description string `json:"description" binding:"max=500"`
	TenantID    *int64 `json:"tenant_id"`
}

func (h *WarehouseHandler) Create(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	var req CreateWarehouseRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	ownerID := tenantID.(int64)
	if role.(string) == "superadmin" && req.TenantID != nil {
		ownerID = *req.TenantID
	}

	warehouse := model.Warehouse{
		TenantID:    ownerID,
		Name:        req.Name,
		Address:     req.Address,
		Description: req.Description,
	}

	if err := service.DB.Create(&warehouse).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to create warehouse"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "data": warehouse})
}

func (h *WarehouseHandler) List(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))
	pageSize, _ := strconv.Atoi(c.DefaultQuery("page_size", "20"))
	if page < 1 {
		page = 1
	}
	if pageSize < 1 || pageSize > 100 {
		pageSize = 20
	}

	query := service.DB.Model(&model.Warehouse{})

	if role.(string) != "superadmin" {
		query = query.Where("tenant_id = ?", tenantID)
	} else if c.Query("tenant_id") != "" {
		query = query.Where("tenant_id = ?", c.Query("tenant_id"))
	}

	if name := c.Query("name"); name != "" {
		query = query.Where("name LIKE ?", "%"+name+"%")
	}
	if address := c.Query("address"); address != "" {
		query = query.Where("address LIKE ?", "%"+address+"%")
	}

	var warehouses []model.Warehouse
	var total int64
	query.Count(&total)
	query.Offset((page - 1) * pageSize).Limit(pageSize).Order("id DESC").Find(&warehouses)

	if len(warehouses) > 0 {
		tenantIDs := make([]int64, len(warehouses))
		for i, w := range warehouses {
			tenantIDs[i] = w.TenantID
		}
		var tenants []model.Tenant
		service.DB.Where("id IN ?", tenantIDs).Find(&tenants)
		tenantMap := make(map[int64]model.Tenant)
		for _, t := range tenants {
			tenantMap[t.ID] = t
		}
		var result []map[string]interface{}
		for _, w := range warehouses {
			result = append(result, map[string]interface{}{
				"id":           w.ID,
				"tenant_id":    w.TenantID,
				"name":         w.Name,
				"address":      w.Address,
				"description":  w.Description,
				"created_at":   w.CreatedAt,
				"updated_at":   w.UpdatedAt,
				"tenant":       tenantMap[w.TenantID],
			})
		}
		c.JSON(http.StatusOK, gin.H{
			"code": 200,
			"data": model.PageResponse{Total: total, Items: result},
		})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"code": 200,
		"data": model.PageResponse{Total: total, Items: warehouses},
	})
}

func (h *WarehouseHandler) Get(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var warehouse model.Warehouse
	if err := service.DB.First(&warehouse, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "warehouse not found"})
		return
	}

	if role.(string) != "superadmin" && warehouse.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "data": warehouse})
}

func (h *WarehouseHandler) Update(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var warehouse model.Warehouse
	if err := service.DB.First(&warehouse, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "warehouse not found"})
		return
	}

	if role.(string) != "superadmin" && warehouse.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	var req CreateWarehouseRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	service.DB.Model(&warehouse).Updates(map[string]interface{}{
		"name":        req.Name,
		"address":     req.Address,
		"description": req.Description,
	})

	c.JSON(http.StatusOK, gin.H{"code": 200, "data": warehouse})
}

func (h *WarehouseHandler) Delete(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var warehouse model.Warehouse
	if err := service.DB.First(&warehouse, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "warehouse not found"})
		return
	}

	if role.(string) != "superadmin" && warehouse.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	service.DB.Delete(&warehouse)
	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "deleted"})
}
