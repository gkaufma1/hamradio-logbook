#!/bin/bash
# Install the ham radio logbook (Apache, PHP, MariaDB) on Linux. Works on:
#
#   Ubuntu, Debian and Raspberry Pi OS
#   Rocky Linux, AlmaLinux and Red Hat Enterprise Linux 8 or 9
#
# The script finds out which one it is running on. For a Mac, use install-mac.sh.
#
#   sudo bash install/install.sh [web folder]
#
# The web folder defaults to /var/www/html/logbook. This is for a fresh
# install: it stops if the web folder or the database already exists.

set -Eeuo pipefail

if [ "$(uname)" = Darwin ]; then
    echo "On a Mac, run this instead, without sudo: bash install/install-mac.sh" >&2
    exit 1
fi

SOURCE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TARGET=${1:-/var/www/html/logbook}
. "$SOURCE/install/common.sh"

# ---- Checks before anything is changed
[ "$(id -u)" = 0 ] || stop "run this as root, for example with sudo."
if command -v apt-get > /dev/null; then
    system=debian
    packages=(apache2 php libapache2-mod-php php-mysql mariadb-server curl)
    apache=apache2
    web_group=www-data
    logs="/var/log/apache2/error.log"
    mysql_installed() { dpkg-query -W -f '${db:Status-Status} ${Package}\n' 'mysql-*server*' 2> /dev/null | grep -q '^installed '; }
elif command -v dnf > /dev/null; then
    system=redhat
    packages=(httpd php php-mysqlnd mariadb-server curl)
    apache=httpd
    web_group=apache
    logs="/var/log/httpd/error_log and /var/log/php-fpm/www-error.log"
    mysql_installed() { rpm -q mysql-server > /dev/null 2>&1 || rpm -q mysql-community-server > /dev/null 2>&1; }
else
    stop "this system is not supported. See the list at the top of this script."
fi
[[ $TARGET == /*/* ]] || stop "the web folder must be a full path, such as /var/www/html/logbook."
[ -d "$(dirname "$TARGET")" ] || [ "$TARGET" = /var/www/html/logbook ] \
    || stop "$(dirname "$TARGET") does not exist."
check_files
if mysql_installed; then
    stop "MySQL is installed, and this script sets up MariaDB, which conflicts with it."
fi
if command -v ss > /dev/null; then
    port80=$(ss -Hltnp 'sport = :80')
    if [ -n "$port80" ] && [[ $port80 != *apache2* && $port80 != *httpd* ]]; then
        stop "another web server is already using port 80, so Apache can't start: $port80"
    fi
fi

ask_questions

# ---- Software
echo "Installing Apache, PHP and MariaDB (anything already installed is kept)..."
if [ $system = debian ]; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y "${packages[@]}"
else
    dnf install -y "${packages[@]}"
fi
check_php
systemctl enable --now mariadb "$apache"

# ---- Database
if ! sql -e "SELECT 1" > /dev/null 2>&1; then
    read -rsp "MariaDB root password: " MYSQL_PWD; echo
    export MYSQL_PWD
    sql -e "SELECT 1" > /dev/null || stop "can't log in to MariaDB as root."
fi
create_database

# ---- Web files
copy_site
chown -R root:root "$TARGET"
# Apache and PHP need to read config.php.
chown "root:$web_group" "$TARGET/config.php"
chmod 640 "$TARGET/config.php"
if command -v restorecon > /dev/null; then restorecon -R "$TARGET"; fi

if systemctl cat php-fpm > /dev/null 2>&1; then systemctl restart php-fpm; fi
systemctl restart "$apache"
finished=yes

# ---- Result
if [[ $TARGET == /var/www/html/* ]]; then
    page=${TARGET#/var/www/html/}/
    show_result "localhost/$page" "$server/$page" "$logs"
else
    echo "The logbook is installed in $TARGET."
fi
