# Store Autoloader

Installs [itsPLK/ps5-webkit-autoloader](https://github.com/itsPLK/ps5-webkit-autoloader) directly into the PS5 **PlayStation Store tile (`NPXS40047`)**, using the Store tile remapper from [X-F1REBALL-X/wk-store](https://github.com/X-F1REBALL-X/wk-store).

- **Upstream stays 100% unmodified** (`ps5-webkit-autoloader/` Git submodule) — `store/store_app_installer.c` replaces upstream's `app_installer.c` at link time.
- Caches PLK's full modular WebKit Autoloader offline on `http://127.0.0.1:18181` and boots directly into **Payload Manager (`pldmgr`)**.
- Includes a standalone **Restore ELF** (`Store_Autoloader_Restore.elf`) to revert the PlayStation Store tile back to stock without touching Payload Manager (`PLDM00001`) or other AppCaches.

---

## How to Compile

### Method 1: Using Docker (Recommended — Windows / macOS / Linux)

1. Build the builder container image (one-time setup):
   ```sh
   docker build -t store-autoloader-builder -f Dockerfile.builder .
   ```

2. Compile both the Store installer and Restore ELFs:
   ```sh
   # On Windows (PowerShell):
   docker run --rm -v "${PWD}:/src" -w /src store-autoloader-builder make all

   # On Linux / macOS:
   docker run --rm -v "$(pwd):/src" -w /src store-autoloader-builder make all
   ```

Outputs:
- `Store_Autoloader_v<version>.elf` — caches PLK's WebKit Autoloader and remaps the PS Store tile.
- `Store_Autoloader_Restore.elf` — restores the stock PlayStation Store tile.

### Method 2: Native Build (Linux / WSL2)

Requires the [PS5 Payload SDK](https://github.com/ps5-payload-dev/sdk) with static `libmicrohttpd` installed under `/opt/ps5-payload-sdk/target` and `rsvg-convert` (`librsvg2-bin`):

```sh
make all SDK=/opt/ps5-payload-sdk
```

---

## Updating to New Upstream PLK Releases

Because `ps5-webkit-autoloader/` is untouched, pulling future exploit, offset, or Payload Manager updates is just:

```sh
git submodule update --remote --recursive
docker run --rm -v "${PWD}:/src" -w /src store-autoloader-builder make clean all
```

---

## Installing on PS5

> **If you currently have `wk-store` installed:** send `WK_Store_Restore_V1.2.4.elf` first and reboot so the stock PlayStation Store database entries are backed up cleanly.

1. Send `Store_Autoloader_v<version>.elf` to `elfldr` on port `9021`.
2. The PS5 browser opens automatically and caches PLK's WebKit Autoloader.
3. Wait for the **"WebKit Autoloader v... cached successfully!"** notification.
4. **Reboot your PS5 once manually** so ShellUI reloads the remapped Store tile.
5. Open the **Store** tile (now labeled **WebKit Autoloader**) to run the jailbreak and Payload Manager offline.

### Restoring the Original PlayStation Store Tile

Send `Store_Autoloader_Restore.elf` to `elfldr` on port `9021`, wait for the confirmation notification, and reboot manually.
