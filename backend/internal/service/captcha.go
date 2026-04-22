package service

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"math/rand"
	"time"
)

type CaptchaService struct {
	secret string
}

func NewCaptchaService(secret string) *CaptchaService {
	return &CaptchaService{secret: secret}
}

type CaptchaResult struct {
	Question  string `json:"question"`
	Signature string `json:"signature"`
}

// Generate creates a random arithmetic question and signs the answer.
func (s *CaptchaService) Generate() CaptchaResult {
	r := rand.New(rand.NewSource(time.Now().UnixNano()))
	a := r.Intn(10) + 1
	b := r.Intn(10) + 1
	ops := []string{"+", "-"}
	op := ops[r.Intn(2)]

	var answer int
	var question string
	switch op {
	case "+":
		answer = a + b
		question = fmt.Sprintf("%d+%d=?", a, b)
	case "-":
		// ensure non-negative result
		if a < b {
			a, b = b, a
		}
		answer = a - b
		question = fmt.Sprintf("%d-%d=?", a, b)
	}

	sig := s.sign(question, fmt.Sprint(answer))
	return CaptchaResult{Question: question, Signature: sig}
}

// Verify checks whether the given answer matches the signed question.
func (s *CaptchaService) Verify(question, answer, signature string) bool {
	expected := s.sign(question, answer)
	return hmac.Equal([]byte(signature), []byte(expected))
}

func (s *CaptchaService) sign(question, answer string) string {
	mac := hmac.New(sha256.New, []byte(s.secret))
	mac.Write([]byte(question + "|" + answer))
	return hex.EncodeToString(mac.Sum(nil))
}
