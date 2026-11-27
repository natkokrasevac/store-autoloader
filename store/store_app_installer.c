/*
 * Link-time replacement for upstream's app_installer.c.
 *
 * Upstream's http_server.c calls installer_install_app_if_needed() when
 * AppCache completes (/install). Instead of creating a separate WKAL00001
 * homescreen app, we remap the PlayStation Store tile (NPXS40047) to
 * http://127.0.0.1:18181/app/index.html.
 */

#include "app_installer.h"
#include "store_remap.h"

int installer_install_app_if_needed(void) {
    return store_remap_apply() < 0 ? -1 : 0;
}
