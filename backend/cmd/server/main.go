package main

import (
	"flag"
	"log"
	"storekeeper/backend/internal/config"
	"storekeeper/backend/internal/router"
	"storekeeper/backend/internal/service"
)

func main() {
	configPath := flag.String("config", "", "path to config.yaml file")
	flag.Parse()

	cfg := config.Load(*configPath)

	service.InitDB(cfg)

	r := router.Setup(cfg)

	addr := ":" + cfg.Server.Port
	log.Printf("server starting on %s", addr)
	if err := r.Run(addr); err != nil {
		log.Fatal("server failed to start:", err)
	}
}
