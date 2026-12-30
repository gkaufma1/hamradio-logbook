#!/bin/bash
# Install the ham radio logbook on a Mac, with Apache, PHP and MariaDB from
# Homebrew (https://brew.sh), which has to be installed first.
#
#   bash install/install-mac.sh
#
# Run it as yourself, without sudo. This is for a fresh install: it stops if
# the logbook or its database already exists.

set -Eeuo pipefail

SOURCE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

if [ "$(uname)" != Darwin ]; then
    echo "This script is for a Mac. On Linux, run: sudo bash install/install.sh" >&2
    exit 1
fi
if [ "$(id -u)" = 0 ]; then
    echo "Run this without sudo. Homebrew does not work as root." >&2
    exit 1
fi
# Homebrew is in /opt/homebrew on Apple silicon and /usr/local on Intel Macs.
for folder in /opt/homebrew/bin /usr/local/bin; do
    if ! command -v brew > /dev/null && [ -x "$folder/brew" ]; then PATH=$folder:$PATH; fi
done
if ! command -v brew > /dev/null; then
    echo "Homebrew is needed. Install it from https://brew.sh and run this again." >&2
    exit 1
fi

PREFIX=$(brew --prefix)
PATH=$PREFIX/bin:$PATH
TARGET=$PREFIX/var/www/logbook
HTTPD_CONF=$PREFIX/etc/httpd/httpd.conf
LOGBOOK_CONF=$PREFIX/etc/httpd/extra/logbook.conf
. "$SOURCE/install/common.sh"

# Put Apache's settings back if a step fails.
conf_backup=
undo_extra() {
    if [ -n "$conf_backup" ]; then
        cp "$conf_backup" "$HTTPD_CONF"
        rm -f "$LOGBOOK_CONF" "$conf_backup"
        brew services restart httpd > /dev/null 2>&1 || true
    fi
}

port_open() { nc -z 127.0.0.1 "$1" > /dev/null 2>&1; }
running() { pgrep -u "$(id -u)" "$1" > /dev/null; }

# Apache's port, from its settings (Homebrew uses 8080).
apache_port() {
    local port=
    if [ -f "$HTTPD_CONF" ]; then
        port=$(sed -nE 's/^[[:space:]]*Listen[[:space:]]+(.*:)?([0-9]+)[[:space:]]*$/\2/p' "$HTTPD_CONF" | head -n 1)
    fi
    echo "${port:-8080}"
}

# ---- Checks before anything is changed
check_files
for other in mysql percona-server; do
    if brew list --versions "$other" > /dev/null 2>&1; then
        stop "$other is installed, and this script sets up MariaDB, which conflicts with it."
    fi
done
if port_open 3306 && ! running mariadbd; then
    stop "another database server is already using port 3306, so MariaDB can't start."
fi
port=$(apache_port)
if port_open "$port" && ! running httpd; then
    stop "another program is already using port $port, so Apache can't start."
fi

ask_questions

# ---- Software
echo "Installing Apache, PHP and MariaDB (anything already installed is kept)..."
export HOMEBREW_NO_INSTALL_UPGRADE=1
brew install httpd php mariadb
check_php
port=$(apache_port)
php_module=$(brew --prefix php)/lib/httpd/modules/libphp.so
[ -f "$php_module" ] || stop "$php_module is missing."
running mariadbd || brew services start mariadb

# ---- Database
for try in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    if port_open 3306; then break; fi
    sleep 1
done
port_open 3306 || stop "MariaDB did not start."
# Homebrew lets either your Mac user or root in without a password.
can_log_in() { sql -e "SELECT User FROM mysql.user LIMIT 1" > /dev/null 2>&1; }
if ! can_log_in; then
    sql() { mariadb -u root "$@"; }
    if ! can_log_in; then
        read -rsp "MariaDB root password: " MYSQL_PWD; echo
        export MYSQL_PWD
        can_log_in || stop "can't log in to MariaDB as root."
    fi
fi
create_database
socket=$(sql -Ne "SELECT @@socket")

# ---- Web files
copy_site

# ---- Apache settings
echo "Setting up Apache..."
conf_backup=$(mktemp)
cp "$HTTPD_CONF" "$conf_backup"
cat > "$LOGBOOK_CONF" <<END
# Ham radio logbook. Written by install-mac.sh.
<IfModule !php_module>
    LoadModule php_module "$php_module"
</IfModule>
<Directory "$TARGET">
    Require all granted
    DirectoryIndex index.php
    php_admin_value mysqli.default_socket "$socket"
    <FilesMatch "\.php\$">
        SetHandler application/x-httpd-php
    </FilesMatch>
</Directory>
END
if ! grep -qF "Include \"$LOGBOOK_CONF\"" "$HTTPD_CONF"; then
    printf '\nInclude "%s"\n' "$LOGBOOK_CONF" >> "$HTTPD_CONF"
fi
"$(brew --prefix httpd)/bin/httpd" -t
brew services restart httpd
finished=yes
rm -f "$conf_backup"

# ---- Result
show_result "localhost:$port/logbook/" "$server:$port/logbook/" "$PREFIX/var/log/httpd/error_log"
