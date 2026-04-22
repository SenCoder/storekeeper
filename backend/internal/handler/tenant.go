package handler

import (
	"net/http"
	"strconv"

	"storekeeper/backend/internal/config"
	"storekeeper/backend/internal/model"
	"storekeeper/backend/internal/service"

	"github.com/gin-gonic/gin"
)

type TenantHandler struct {
	cfg *config.Config
}

func NewTenantHandler(cfg *config.Config) *TenantHandler {
	return &TenantHandler{cfg: cfg}
}

type CreateTenantRequest struct {
	Name        string `json:"name" binding:"required,max=100"`
	Description string `json:"description" binding:"max=500"`
}

func (h *TenantHandler) List(c *gin.Context) {
	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))
	pageSize, _ := strconv.Atoi(c.DefaultQuery("page_size", "20"))
	if page < 1 {
		page = 1
	}
	if pageSize < 1 || pageSize > 100 {
		pageSize = 20
	}

	var tenants []model.Tenant
	var total int64
	service.DB.Model(&model.Tenant{}).Count(&total)
	service.DB.Offset((page - 1) * pageSize).Limit(pageSize).Order("id DESC").Find(&tenants)

	c.JSON(http.StatusOK, gin.H{
		"code": 200,
		"data": model.PageResponse{Total: total, Items: tenants},
	})
}

func (h *TenantHandler) Get(c *gin.Context) {
	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var tenant model.Tenant
	if err := service.DB.First(&tenant, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "tenant not found"})
		return
	}
	c.JSON(http.StatusOK, gin.H{"code": 200, "data": tenant})
}

func (h *TenantHandler) Create(c *gin.Context) {
	var req CreateTenantRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	tenant := model.Tenant{
		Name:        req.Name,
		Description: req.Description,
	}

	if err := service.DB.Create(&tenant).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to create tenant"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "data": tenant})
}

func (h *TenantHandler) Update(c *gin.Context) {
	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var tenant model.Tenant
	if err := service.DB.First(&tenant, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "tenant not found"})
		return
	}

	var req CreateTenantRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	service.DB.Model(&tenant).Updates(map[string]interface{}{
		"name":        req.Name,
		"description": req.Description,
	})

	c.JSON(http.StatusOK, gin.H{"code": 200, "data": tenant})
}

func (h *TenantHandler) Delete(c *gin.Context) {
	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)

	// Check if tenant has users
	var userCount int64
	service.DB.Model(&model.User{}).Where("tenant_id = ?", id).Count(&userCount)
	if userCount > 0 {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": "租户下有用户，无法删除"})
		return
	}

	// Check if tenant has warehouses
	var warehouseCount int64
	service.DB.Model(&model.Warehouse{}).Where("tenant_id = ?", id).Count(&warehouseCount)
	if warehouseCount > 0 {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": "租户下有仓库，无法删除"})
		return
	}

	result := service.DB.Delete(&model.Tenant{}, id)
	if result.Error != nil || result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "tenant not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "deleted"})
}
