.PHONY: setup build run dev test release clean
setup:
	./scripts/preflight.sh
build:
	./scripts/build.sh
run:
	@test -d dist/TutoFrame.app || ./scripts/build.sh
	open dist/TutoFrame.app
dev:
	./scripts/build.sh debug
	open dist/dev/TutoFrame.app
test:
	./scripts/test.sh
release:
	./scripts/release.sh
clean:
	./scripts/clean.sh
