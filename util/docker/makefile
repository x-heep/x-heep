ROOT_DIR 			:= $(shell git rev-parse --show-toplevel)
TAG 				?= $(shell git describe --tags --abbrev=0)
GITHUB_REPOSITORY 	:= ghcr.io/x-heep/x-heep
IMAGE_NAME 			:= x-heep-toolchain
IMAGE_ID 			:= $(GITHUB_REPOSITORY)/$(IMAGE_NAME)
PLATFORM 			?= linux/amd64
RUNFLAGS			?= --rm
DOCKERFILE			?= ./dockerfile
VIVADO_ROOT			?=

# User targets

# Try to download the image corresponding to the current revision, else default to 'latest'
.PHONY: docker-pull
docker-pull:
	docker pull --platform $(PLATFORM) $(IMAGE_ID):$(TAG) || docker pull --platform $(PLATFORM) $(IMAGE_ID):latest

# Spawn a Docker container and mount the X-HEEP directory in `/workspace/x-heep`
# VIVADO_ROOT optionally enables Vivado and its shared Xilinx installation.
.PHONY: docker-run
docker-run:
	@set -e; \
	docker_user="$$(id -u):$$(id -g)"; \
	if docker info --format '{{json .SecurityOptions}}' 2>/dev/null | grep -q 'name=rootless'; then \
		docker_user=0:0; \
	fi; \
	set -- --platform $(PLATFORM) --user "$$docker_user" --env HOME=/tmp; \
	vivado_root="$(VIVADO_ROOT)"; \
	if [ -n "$$vivado_root" ]; then \
		case "$$vivado_root" in \
			/*) ;; \
			*) printf 'VIVADO_ROOT must be an absolute path\n' >&2; exit 1 ;; \
		esac; \
		vivado_root=$$(realpath -e -- "$$vivado_root"); \
		if [ ! -r "$$vivado_root/settings64.sh" ]; then \
			printf 'Cannot read %s/settings64.sh\n' "$$vivado_root" >&2; exit 1; \
		fi; \
		xilinx_root=$$vivado_root; \
		vivado_parent=$$(dirname "$$vivado_root"); \
		case "$$(basename "$$vivado_root"):$$(basename "$$vivado_parent")" in \
			Vivado:*|*:Vivado) \
				installation_root=$$(dirname "$$vivado_parent"); \
				case "$$(basename "$$installation_root")" in \
					Xilinx|xilinx|AMD|amd) xilinx_root=$$installation_root ;; \
				esac ;; \
		esac; \
		case "$$xilinx_root" in \
			/|/usr|/usr/local|/opt|/tools|/home|/tmp|/workspace) \
				printf 'Use a dedicated Xilinx installation directory, not %s\n' "$$xilinx_root" >&2; exit 1 ;; \
		esac; \
		set -- "$$@" -v "$$xilinx_root:$$xilinx_root:ro" --env "VIVADO_ROOT=$$vivado_root"; \
	fi; \
	docker run "$$@" $(RUNFLAGS) -it -v "$(ROOT_DIR):/workspace/x-heep" $(IMAGE_ID):$(TAG)

# Build the image locally
.PHONY: docker-build
docker-build: toolchain.tar.gz
	docker build --platform $(PLATFORM) -t $(IMAGE_ID):$(TAG) -f $(DOCKERFILE) "$(ROOT_DIR)" --build-arg toolchain_path=util/docker/$<
	$(RM) $<

toolchain.tar.gz:
	wget $$(curl -s https://api.github.com/repos/x-heep/x-heep/releases/latest | grep -o 'https://[^"]*ubuntu2204.tar.gz' | head -n 1) -O $@
