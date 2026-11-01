.PHONY: build run clean settings.json

ENGINE ?= $(shell command -v podman >/dev/null 2>&1 && echo podman || echo docker)
ifeq ($(ENGINE),podman)
IMAGE := localhost/cclaude:latest
else
IMAGE := cclaude:latest
endif

build:
	$(ENGINE) build --no-cache -t $(IMAGE) .

run:
	$(ENGINE) run --rm -it $(IMAGE)

./out/claude:
	$(ENGINE) rm -f tmp-build-cclaude >/dev/null 2>&1 || true
	$(ENGINE) create --name tmp-build-cclaude $(IMAGE)
	$(ENGINE) cp tmp-build-cclaude:/home/claude ./out/claude
	$(ENGINE) rm tmp-build-cclaude

clean:
	rm -rf ./out/claude

./out/claude/settings.json:
	cp ./settings.json ./out/claude/.claude/settings.json

./out/claude/.config/nvim/init.lua: ./init.lua
	mkdir -p ./out/claude/.config/nvim
	cp ./init.lua ./out/claude/.config/nvim/init.lua

rebuild: clean build ./out/claude ./out/claude/settings.json ./out/claude/.config/nvim/init.lua
