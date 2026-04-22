package handler

import (
	"net/http"
	"storekeeper/backend/internal/config"
	"storekeeper/backend/internal/model"
	"storekeeper/backend/internal/service"
	"strconv"

	"github.com/gin-gonic/gin"
	"golang.org/x/crypto/bcrypt"
)

type UserHandler struct {
	cfg *config.Config
}

func NewUserHandler(cfg *config.Config) *UserHandler {
	return &UserHandler{cfg: cfg}
}

func (h *UserHandler) List(c *gin.Context) {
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

	query := service.DB.Model(&model.User{})

	if role.(string) != "superadmin" {
		query = query.Where("tenant_id = ?", tenantID)
	} else if c.Query("tenant_id") != "" {
		query = query.Where("tenant_id = ?", c.Query("tenant_id"))
	}

	var users []model.User
	var total int64
	query.Count(&total)
	query.Offset((page - 1) * pageSize).Limit(pageSize).Order("id DESC").Find(&users)

	c.JSON(http.StatusOK, gin.H{
		"code": 200,
		"data": model.PageResponse{Total: total, Items: users},
	})
}

func (h *UserHandler) Get(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var user model.User
	if err := service.DB.First(&user, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "user not found"})
		return
	}
	if role.(string) != "superadmin" && user.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}
	c.JSON(http.StatusOK, gin.H{"code": 200, "data": user})
}

type UpdateRoleRequest struct {
	Role string `json:"role" binding:"required,oneof=user tenantadmin"`
}

type AddUserToTenantRequest struct {
	UserID int64  `json:"user_id" binding:"required"`
	Role   string `json:"role" binding:"required,oneof=user tenantadmin"`
}

func (h *UserHandler) AddToTenant(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	var req AddUserToTenantRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	var user model.User
	if err := service.DB.First(&user, req.UserID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "user not found"})
		return
	}

	// Only allow adding users with tenant_id = 0
	if user.TenantID != 0 {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": "user already belongs to a tenant"})
		return
	}

	targetTenantID := tenantID.(int64)
	if role.(string) == "superadmin" {
		targetTenantID, _ = strconv.ParseInt(c.Query("tenant_id"), 10, 64)
		if targetTenantID == 0 {
			c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": "tenant_id is required"})
			return
		}
	}

	result := service.DB.Model(&user).Updates(map[string]interface{}{
		"tenant_id": targetTenantID,
		"role":      req.Role,
	})
	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to add user to tenant"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "user added to tenant"})
}

func (h *UserHandler) ListAvailable(c *gin.Context) {
	role, _ := c.Get("role")

	// Only show users with tenant_id = 0
	var users []model.User
	query := service.DB.Model(&model.User{}).Where("tenant_id = 0")
	if role.(string) != "superadmin" {
		// Tenant admin can only add users from their own tenant pool
		query = query.Where("tenant_id = 0")
	}
	query.Order("id ASC").Find(&users)

	c.JSON(http.StatusOK, gin.H{
		"code": 200,
		"data": users,
	})
}

func (h *UserHandler) RemoveFromTenant(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var user model.User
	if err := service.DB.First(&user, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "user not found"})
		return
	}

	// Superadmin can remove from any tenant, others only from their own
	if role.(string) != "superadmin" && user.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	result := service.DB.Model(&user).Updates(map[string]interface{}{
		"tenant_id": 0,
		"role":      "user",
	})
	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to remove user from tenant"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "user removed from tenant"})
}

func (h *UserHandler) UpdateRole(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var user model.User
	if err := service.DB.First(&user, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "user not found"})
		return
	}
	if role.(string) != "superadmin" && user.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	var req UpdateRoleRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	result := service.DB.Model(&model.User{}).Where("id = ?", id).Update("role", req.Role)
	if result.Error != nil || result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "user not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "role updated"})
}

func (h *UserHandler) ResetPassword(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var user model.User
	if err := service.DB.First(&user, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "user not found"})
		return
	}
	if role.(string) != "superadmin" && user.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	hashedPassword, err := bcrypt.GenerateFromPassword([]byte("123456"), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to reset password"})
		return
	}

	if err := service.DB.Model(&user).Update("password", string(hashedPassword)).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to reset password"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "password reset to default"})
}
