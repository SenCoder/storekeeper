package handler

import (
	"fmt"
	"net/http"
	"strconv"
	"time"

	"storekeeper/backend/internal/config"
	"storekeeper/backend/internal/model"
	"storekeeper/backend/internal/service"

	"github.com/gin-gonic/gin"
)

type ItemHandler struct {
	cfg *config.Config
}

func NewItemHandler(cfg *config.Config) *ItemHandler {
	return &ItemHandler{cfg: cfg}
}

type CreateItemRequest struct {
	WarehouseID int64   `json:"warehouse_id" binding:"required"`
	Name        string  `json:"name" binding:"required,max=100"`
	Code        string  `json:"code" binding:"max=50"`
	Quantity    int     `json:"quantity"`
	Weight      float64 `json:"weight"`
	Length      float64 `json:"length"`
	Width       float64 `json:"width"`
	Height      float64 `json:"height"`
	ImageURLs   string  `json:"image_urls"`
	Attributes  string  `json:"attributes"`
}

type UpdateItemRequest struct {
	WarehouseID *int64   `json:"warehouse_id"`
	Name        string   `json:"name"`
	Code        string   `json:"code"`
	Quantity    *int     `json:"quantity"`
	Weight      *float64 `json:"weight"`
	Length      *float64 `json:"length"`
	Width       *float64 `json:"width"`
	Height      *float64 `json:"height"`
	ImageURLs   string   `json:"image_urls"`
	Attributes  string   `json:"attributes"`
}

func (h *ItemHandler) Create(c *gin.Context) {
	userID, _ := c.Get("user_id")
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	var req CreateItemRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	var warehouse model.Warehouse
	if err := service.DB.Where("id = ?", req.WarehouseID).First(&warehouse).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "warehouse not found"})
		return
	}

	// Non-superadmin: verify they own the warehouse
	if role.(string) != "superadmin" && warehouse.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	item := model.Item{
		TenantID:    warehouse.TenantID,
		WarehouseID: req.WarehouseID,
		Name:        req.Name,
		Code:        req.Code,
		Quantity:    req.Quantity,
		Weight:      req.Weight,
		Length:      req.Length,
		Width:       req.Width,
		Height:      req.Height,
		ImageURLs:   req.ImageURLs,
		Attributes:  req.Attributes,
		Status:      "active",
	}

	if err := service.DB.Create(&item).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to create item"})
		return
	}

	h.logOperation(item.ID, userID.(int64), "create", "", "", "", "Item created")

	c.JSON(http.StatusOK, gin.H{"code": 200, "data": item})
}

func (h *ItemHandler) List(c *gin.Context) {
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

	query := service.DB.Model(&model.Item{}).Joins("JOIN warehouses ON warehouses.id = items.warehouse_id")

	if role.(string) != "superadmin" {
		query = query.Where("items.tenant_id = ?", tenantID)
	} else if tid := c.Query("tenant_id"); tid != "" {
		query = query.Where("items.tenant_id = ?", tid)
	}

	if warehouseID := c.Query("warehouse_id"); warehouseID != "" {
		query = query.Where("items.warehouse_id = ?", warehouseID)
	}
	if name := c.Query("name"); name != "" {
		query = query.Where("items.name LIKE ?", "%"+name+"%")
	}
	if code := c.Query("code"); code != "" {
		query = query.Where("items.code = ?", code)
	}
	if status := c.Query("status"); status != "" {
		query = query.Where("items.status = ?", status)
	}

	var items []model.Item
	var total int64
	query.Count(&total)
	query.Offset((page - 1) * pageSize).Limit(pageSize).Order("items.id DESC").Find(&items)

	if len(items) > 0 {
		warehouseIDs := make([]int64, len(items))
		for i, item := range items {
			warehouseIDs[i] = item.WarehouseID
		}
		var warehouses []model.Warehouse
		service.DB.Where("id IN ?", warehouseIDs).Find(&warehouses)
		warehouseMap := make(map[int64]model.Warehouse)
		for _, w := range warehouses {
			warehouseMap[w.ID] = w
		}
		var result []map[string]interface{}
		for _, item := range items {
			result = append(result, map[string]interface{}{
				"id":           item.ID,
				"tenant_id":    item.TenantID,
				"warehouse_id": item.WarehouseID,
				"name":         item.Name,
				"code":         item.Code,
				"quantity":     item.Quantity,
				"weight":       item.Weight,
				"length":       item.Length,
				"width":        item.Width,
				"height":       item.Height,
				"image_urls":   item.ImageURLs,
				"attributes":   item.Attributes,
				"status":       item.Status,
				"created_at":   item.CreatedAt,
				"updated_at":   item.UpdatedAt,
				"warehouse":    warehouseMap[item.WarehouseID],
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
		"data": model.PageResponse{Total: total, Items: items},
	})
}

func (h *ItemHandler) Get(c *gin.Context) {
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var item model.Item
	if err := service.DB.First(&item, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "item not found"})
		return
	}

	if role.(string) != "superadmin" && item.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "data": item})
}

func (h *ItemHandler) Update(c *gin.Context) {
	userID, _ := c.Get("user_id")
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var item model.Item
	if err := service.DB.First(&item, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "item not found"})
		return
	}

	if role.(string) != "superadmin" && item.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	var req UpdateItemRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	type fieldChange struct {
		field string
		old   string
		new   string
	}
	var changes []fieldChange
	updates := map[string]interface{}{}

	if req.WarehouseID != nil && *req.WarehouseID != item.WarehouseID {
		var newWarehouse model.Warehouse
		if err := service.DB.First(&newWarehouse, *req.WarehouseID).Error; err != nil {
			c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "warehouse not found"})
			return
		}
		if role.(string) != "superadmin" && newWarehouse.TenantID != tenantID.(int64) {
			c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
			return
		}
		var oldWarehouse model.Warehouse
		service.DB.First(&oldWarehouse, item.WarehouseID)
		changes = append(changes, fieldChange{"warehouse", oldWarehouse.Name, newWarehouse.Name})
		updates["warehouse_id"] = *req.WarehouseID
	}

	if req.Name != "" && req.Name != item.Name {
		changes = append(changes, fieldChange{"name", item.Name, req.Name})
	}
	if req.Code != "" && req.Code != item.Code {
		changes = append(changes, fieldChange{"code", item.Code, req.Code})
	}
	if req.Quantity != nil && *req.Quantity != item.Quantity {
		changes = append(changes, fieldChange{"quantity", strconv.Itoa(item.Quantity), strconv.Itoa(*req.Quantity)})
	}
	if req.Weight != nil && *req.Weight != item.Weight {
		changes = append(changes, fieldChange{"weight", fmt.Sprintf("%.2f", item.Weight), fmt.Sprintf("%.2f", *req.Weight)})
	}
	if req.Length != nil && *req.Length != item.Length {
		changes = append(changes, fieldChange{"length", fmt.Sprintf("%.2f", item.Length), fmt.Sprintf("%.2f", *req.Length)})
	}
	if req.Width != nil && *req.Width != item.Width {
		changes = append(changes, fieldChange{"width", fmt.Sprintf("%.2f", item.Width), fmt.Sprintf("%.2f", *req.Width)})
	}
	if req.Height != nil && *req.Height != item.Height {
		changes = append(changes, fieldChange{"height", fmt.Sprintf("%.2f", item.Height), fmt.Sprintf("%.2f", *req.Height)})
	}
	if req.ImageURLs != "" && req.ImageURLs != item.ImageURLs {
		changes = append(changes, fieldChange{"image_urls", item.ImageURLs, req.ImageURLs})
	}

	if req.Name != "" {
		updates["name"] = req.Name
	}
	if req.Code != "" {
		updates["code"] = req.Code
	}
	if req.Quantity != nil {
		updates["quantity"] = *req.Quantity
	}
	if req.Weight != nil {
		updates["weight"] = *req.Weight
	}
	if req.Length != nil {
		updates["length"] = *req.Length
	}
	if req.Width != nil {
		updates["width"] = *req.Width
	}
	if req.Height != nil {
		updates["height"] = *req.Height
	}
	if req.ImageURLs != "" {
		updates["image_urls"] = req.ImageURLs
	}
	if req.Attributes != "" {
		updates["attributes"] = req.Attributes
	}

	service.DB.Model(&item).Updates(updates)

	for _, ch := range changes {
		h.logOperation(item.ID, userID.(int64), "update", ch.field, ch.old, ch.new, "Item updated")
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "data": item})
}

func (h *ItemHandler) Offshelf(c *gin.Context) {
	userID, _ := c.Get("user_id")
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var item model.Item
	if err := service.DB.First(&item, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "item not found"})
		return
	}

	if role.(string) != "superadmin" && item.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	service.DB.Model(&item).Update("status", "offshelf")
	h.logOperation(item.ID, userID.(int64), "offshelf", "status", "active", "offshelf", "Item offshelved")

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "item offshelved"})
}

func (h *ItemHandler) Onshelf(c *gin.Context) {
	userID, _ := c.Get("user_id")
	tenantID, _ := c.Get("tenant_id")
	role, _ := c.Get("role")

	id, _ := strconv.ParseInt(c.Param("id"), 10, 64)
	var item model.Item
	if err := service.DB.First(&item, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "item not found"})
		return
	}

	if role.(string) != "superadmin" && item.TenantID != tenantID.(int64) {
		c.JSON(http.StatusForbidden, gin.H{"code": 403, "message": "access denied"})
		return
	}

	service.DB.Model(&item).Update("status", "active")
	h.logOperation(item.ID, userID.(int64), "onshelf", "status", "offshelf", "active", "Item onshelved")

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "item onshelved"})
}

func (h *ItemHandler) OperationLogs(c *gin.Context) {
	itemID, _ := strconv.ParseInt(c.Param("id"), 10, 64)

	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))
	pageSize, _ := strconv.Atoi(c.DefaultQuery("page_size", "20"))
	if page < 1 {
		page = 1
	}
	if pageSize < 1 || pageSize > 100 {
		pageSize = 20
	}

	var logs []model.OperationLog
	var total int64
	service.DB.Model(&model.OperationLog{}).Where("item_id = ?", itemID).Count(&total)
	service.DB.Where("item_id = ?", itemID).Offset((page - 1) * pageSize).Limit(pageSize).Order("id DESC").Find(&logs)

	c.JSON(http.StatusOK, gin.H{
		"code": 200,
		"data": model.PageResponse{Total: total, Items: logs},
	})
}

func (h *ItemHandler) GetPresignedURL(c *gin.Context) {
	fileName := c.Query("file_name")
	if fileName == "" {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": "file_name is required"})
		return
	}

	key := fmt.Sprintf("items/%d/%s", time.Now().UnixMilli(), fileName)
	url := fmt.Sprintf("https://%s.%s/%s", h.cfg.OSS.BucketName, h.cfg.OSS.Endpoint, key)

	c.JSON(http.StatusOK, gin.H{
		"code": 200,
		"data": gin.H{
			"upload_url": url,
			"key":        key,
		},
	})
}

func (h *ItemHandler) logOperation(itemID, operatorID int64, opType, field, oldVal, newVal, remark string) {
	log := model.OperationLog{
		ItemID:        itemID,
		OperatorID:    operatorID,
		OperationType: opType,
		FieldChanged:  field,
		OldValue:      oldVal,
		NewValue:      newVal,
		Remark:        remark,
	}
	service.DB.Create(&log)
}
