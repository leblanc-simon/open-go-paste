VERSION := $(shell git tag | tail -n1)
MKFILE_PATH := $(abspath $(lastword $(MAKEFILE_LIST)))
CURRENT_DIR := $(patsubst %/,%,$(dir $(MKFILE_PATH)))
OUTDIR := ${CURRENT_DIR}/release/${VERSION}
BUILD_PATH := $(CURRENT_DIR)/build
PLATFORMS := linux/amd64 linux/arm64 darwin/amd64 darwin/arm64 windows/amd64

# The version is compiled in, so --version reports the tag the binary was cut
# from rather than the "develop" default.
LDFLAGS := -X 'main.version=$(VERSION)'


help:
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

$(OUTDIR):
	rm -fr $(OUTDIR) || true
	mkdir -p $(OUTDIR)

debug: ## Build a debug version
	cd $(CURRENT_DIR)/server; go build -ldflags "$(LDFLAGS)" -o open-go-paste .

prod: $(OUTDIR) ## Build a production version
	cd $(CURRENT_DIR)/server; go build -ldflags "-s -w $(LDFLAGS)" -o $(OUTDIR)/server/open-go-paste .

# The templates and the assets are embedded in the binary, only the paste
# storage has to be shipped alongside it.
release: prod ## Generate a production release
	mkdir -p $(OUTDIR)/datas
	tar -cjf $(OUTDIR)/../open-go-paste-$(VERSION).tar.bz2 -C $(OUTDIR) .
	rm -fr $(OUTDIR) || true

binaries: ## Build the static binaries published by the release workflow
	mkdir -p $(BUILD_PATH)
	cd $(CURRENT_DIR)/server; set -e; for platform in $(PLATFORMS); do \
		os=$${platform%/*}; arch=$${platform#*/}; ext=; \
		if [ "$$os" = windows ]; then ext=.exe; fi; \
		CGO_ENABLED=0 GOOS=$$os GOARCH=$$arch go build -trimpath -ldflags "-s -w $(LDFLAGS)" \
			-o $(BUILD_PATH)/open-go-paste-$(VERSION)-$$os-$$arch$$ext .; \
	done

.PHONY: help binaries
.DEFAULT_GOAL := help
.SHELLFLAGS += -e
