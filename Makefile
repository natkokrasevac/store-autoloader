# Store Autoloader — PLK ps5-webkit-autoloader installed into the PS5 Store tile (NPXS40047).
# Submodule (ps5-webkit-autoloader/) is kept completely unmodified for zero-conflict updates.

PYTHON   := python3
SDK      ?= /opt/ps5-payload-sdk
CC       := $(SDK)/bin/prospero-clang
STRIP    := $(SDK)/bin/prospero-strip
TARGET   := $(SDK)/target

UPSTREAM         := ps5-webkit-autoloader
LOADER           := $(UPSTREAM)/third_party/ps5-webkit-remote-loader
INSTALLER_COMMON := $(LOADER)/installer/common

# Default to clean stable versioning (e.g. 0.8.4); override with BUILD_TYPE=dev
BUILD_TYPE ?= stable
export BUILD_TYPE

# Upstream version (computed once per make invocation)
ifndef BUILD_VERSION
BUILD_VERSION := $(shell BUILD_TYPE=$(BUILD_TYPE) $(PYTHON) $(UPSTREAM)/tools/gen_version.py --print)
endif
export BUILD_VERSION

# Upstream common sources EXCEPT app_installer.c (replaced at link time by store/store_app_installer.c)
UPSTREAM_COMMON_SRCS := \
	$(INSTALLER_COMMON)/ps5_launcher.c \
	$(INSTALLER_COMMON)/log.c \
	$(INSTALLER_COMMON)/notification.c \
	$(INSTALLER_COMMON)/inflate.c \
	$(INSTALLER_COMMON)/webkit_cleaner.c \
	$(INSTALLER_COMMON)/simulate_corrupt.c

UPSTREAM_SRCS := \
	$(UPSTREAM)/src/main.c \
	$(UPSTREAM)/src/http_server.c \
	$(UPSTREAM)/include/file_registry.c \
	$(UPSTREAM_COMMON_SRCS)

# Store tile-remapper module
STORE_DIR  := store
STORE_GEN  := $(STORE_DIR)/build
STORE_SRCS := \
	$(STORE_DIR)/store_app_installer.c \
	$(STORE_DIR)/store_remap.c \
	$(STORE_DIR)/tile_edit.c \
	$(STORE_DIR)/files.c \
	$(STORE_DIR)/toast.c

SQLITE_SRC   := $(STORE_DIR)/third_party/sqlite3.c
SQLITE_FLAGS := -DSQLITE_THREADSAFE=0 -DSQLITE_OMIT_LOAD_EXTENSION \
                -DSQLITE_DEFAULT_MEMSTATUS=0 -w

CFLAGS  := -Os -Wall -ffunction-sections -fdata-sections \
           -I$(UPSTREAM)/include -I$(INSTALLER_COMMON) \
           -I$(STORE_DIR) -I$(STORE_GEN) -I$(STORE_DIR)/third_party \
           -I$(TARGET)/include
LDFLAGS := -Wl,--gc-sections
LIBS    := $(TARGET)/lib/libmicrohttpd.a -L$(TARGET)/lib -lpthread \
           -lSceNetCtl -lSceUserService -lSceSystemService -lSceAppInstUtil

STORE_ELF   := Store_Autoloader_v$(BUILD_VERSION).elf
RESTORE_ELF := Store_Autoloader_Restore.elf

.PHONY: all store restore upstream-prep clean

all: store restore

# Build upstream's AppCache file registry and icon0.png without modifying upstream/
upstream-prep:
	$(MAKE) -C $(UPSTREAM) BUILD_VERSION=$(BUILD_VERSION) registry icons

$(STORE_GEN)/pic0.png: $(UPSTREAM)/assets/icon.svg $(STORE_DIR)/tools/gen_tile_art.py
	@mkdir -p $(STORE_GEN)
	$(PYTHON) $(STORE_DIR)/tools/gen_tile_art.py $< $@

$(STORE_GEN)/icon_png.h: $(UPSTREAM)/assets/icon0.png $(STORE_DIR)/tools/embed_png.py
	@mkdir -p $(STORE_GEN)
	$(PYTHON) $(STORE_DIR)/tools/embed_png.py $< $@ icon_png

$(STORE_GEN)/pic0_png.h: $(STORE_GEN)/pic0.png $(STORE_DIR)/tools/embed_png.py
	@mkdir -p $(STORE_GEN)
	$(PYTHON) $(STORE_DIR)/tools/embed_png.py $< $@ pic0_png

$(STORE_GEN)/sqlite3.o: $(SQLITE_SRC)
	@mkdir -p $(STORE_GEN)
	$(CC) -Os -ffunction-sections -fdata-sections -I$(TARGET)/include $(SQLITE_FLAGS) -c -o $@ $<

store: upstream-prep $(STORE_GEN)/icon_png.h $(STORE_GEN)/pic0_png.h $(STORE_GEN)/sqlite3.o
	@echo "Building $(STORE_ELF) (PS Store tile NPXS40047 -> PLK WebKit Autoloader :18181)..."
	$(CC) $(CFLAGS) $(LDFLAGS) -o $(STORE_ELF) \
		$(UPSTREAM_SRCS) $(STORE_SRCS) $(STORE_GEN)/sqlite3.o $(LIBS)
	$(STRIP) $(STORE_ELF)
	@echo "Built $(STORE_ELF)"

restore: $(STORE_GEN)/sqlite3.o
	@echo "Building $(RESTORE_ELF) (Restore PS Store tile NPXS40047)..."
	$(CC) -Os -Wall -ffunction-sections -fdata-sections \
		-I$(STORE_DIR) -I$(STORE_DIR)/third_party -I$(TARGET)/include $(LDFLAGS) \
		-o $(RESTORE_ELF) \
		$(STORE_DIR)/restore_main.c $(STORE_DIR)/toast.c $(STORE_DIR)/files.c \
		$(STORE_DIR)/appcache_clean.c $(STORE_GEN)/sqlite3.o \
		-L$(TARGET)/lib -lpthread -lSceNetCtl -lSceUserService -lSceSystemService
	$(STRIP) $(RESTORE_ELF)
	@echo "Built $(RESTORE_ELF)"

clean:
	rm -rf $(STORE_GEN)
	rm -f Store_Autoloader_v*.elf $(RESTORE_ELF)
	$(MAKE) -C $(UPSTREAM) clean
