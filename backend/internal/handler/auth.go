package handler

import (
	"net/http"
	"storekeeper/backend/internal/config"
	"storekeeper/backend/internal/model"
	"storekeeper/backend/internal/service"

	"github.com/gin-gonic/gin"
	"golang.org/x/crypto/bcrypt"
)

type AuthHandler struct {
	cfg        *config.Config
	captchaSvc *service.CaptchaService
}

func NewAuthHandler(cfg *config.Config) *AuthHandler {
	return &AuthHandler{
		cfg:        cfg,
		captchaSvc: service.NewCaptchaService(cfg.JWT.Secret),
	}
}

func (h *AuthHandler) Captcha(c *gin.Context) {
	result := h.captchaSvc.Generate()
	c.JSON(http.StatusOK, gin.H{"code": 200, "data": result})
}

type RegisterRequest struct {
	Username         string `json:"username" binding:"required,min=3,max=50"`
	Password         string `json:"password" binding:"required,min=6"`
	CaptchaQuestion  string `json:"captcha_question" binding:"required"`
	CaptchaAnswer    string `json:"captcha_answer" binding:"required"`
	CaptchaSignature string `json:"captcha_signature" binding:"required"`
}

func (h *AuthHandler) Register(c *gin.Context) {
	var req RegisterRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	if !h.captchaSvc.Verify(req.CaptchaQuestion, req.CaptchaAnswer, req.CaptchaSignature) {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": "验证码不正确"})
		return
	}

	// Get default tenant
	var tenant model.Tenant
	if err := service.DB.First(&tenant).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "系统未配置租户"})
		return
	}

	hashedPassword, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to hash password"})
		return
	}

	user := model.User{
		TenantID: tenant.ID,
		Username: req.Username,
		Password: string(hashedPassword),
		Role:     "user",
	}

	result := service.DB.Create(&user)
	if result.Error != nil {
		c.JSON(http.StatusConflict, gin.H{"code": 409, "message": "username already exists"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "registered successfully"})
}

type LoginRequest struct {
	Username         string `json:"username" binding:"required"`
	Password         string `json:"password" binding:"required"`
	CaptchaQuestion  string `json:"captcha_question" binding:"required"`
	CaptchaAnswer    string `json:"captcha_answer" binding:"required"`
	CaptchaSignature string `json:"captcha_signature" binding:"required"`
}

type LoginResponse struct {
	Token    string `json:"token"`
	Role     string `json:"role"`
	ID       int64  `json:"id"`
	Username string `json:"username"`
	TenantID int64  `json:"tenant_id"`
	TenantName string `json:"tenant_name"`
}

func (h *AuthHandler) Login(c *gin.Context) {
	var req LoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	if !h.captchaSvc.Verify(req.CaptchaQuestion, req.CaptchaAnswer, req.CaptchaSignature) {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": "验证码不正确"})
		return
	}

	var user model.User
	result := service.DB.Where("username = ?", req.Username).First(&user)
	if result.Error != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"code": 401, "message": "invalid username or password"})
		return
	}

	if err := bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(req.Password)); err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"code": 401, "message": "invalid username or password"})
		return
	}

	// Get tenant name
	var tenant model.Tenant
	if user.TenantID > 0 {
		service.DB.First(&tenant, user.TenantID)
	}

	token, err := service.GenerateToken(user.ID, user.TenantID, user.Role, h.cfg.JWT.Secret, h.cfg.JWT.ExpireHour)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to generate token"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"code":    200,
		"message": "login successful",
		"data":    LoginResponse{Token: token, Role: user.Role, ID: user.ID, Username: user.Username, TenantID: user.TenantID, TenantName: tenant.Name},
	})
}

type ChangePasswordRequest struct {
	OldPassword string `json:"old_password" binding:"required"`
	NewPassword string `json:"new_password" binding:"required,min=6"`
}

func (h *AuthHandler) ChangePassword(c *gin.Context) {
	userID, _ := c.Get("user_id")

	var req ChangePasswordRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"code": 400, "message": err.Error()})
		return
	}

	var user model.User
	if err := service.DB.First(&user, userID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"code": 404, "message": "user not found"})
		return
	}

	if err := bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(req.OldPassword)); err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"code": 401, "message": "当前密码不正确"})
		return
	}

	hashedPassword, err := bcrypt.GenerateFromPassword([]byte(req.NewPassword), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"code": 500, "message": "failed to hash password"})
		return
	}

	service.DB.Model(&user).Update("password", string(hashedPassword))

	c.JSON(http.StatusOK, gin.H{"code": 200, "message": "password changed successfully"})
}
