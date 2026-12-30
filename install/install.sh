#!/bin/bash
# Install the ham radio logbook (Apache, PHP, MariaDB). Works on:
#
#   Ubuntu, Debian and Raspberry Pi OS
#   Rocky Linux, AlmaLinux and Red Hat Enterprise Linux 8 or 9
#
# The script finds out which one it is running on.
#
#   sudo bash install/install.sh [web folder]
#
# The web folder defaults to /var/www/html/logbook. This is for a fresh
# install: it stops if the web folder or the database already exists.

set -Eeuo pipefail

SOURCE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TARGET=${1:-/var/www/html/logbook}
DATABASE=logbook
DB_USER=logbook

# Files the site needs. Older unused pages and the installer stay behind.
FILES=(addQso.php config.php editForm.php favicon.ico footer.html functions.php
    get_country_list.php get_freq.php header.php index.php login.php logout.php
    main.php menu.html qso.php qsoHtmlTableHeader.php qsoTable.php search.php
    stats.php style.css img js)

# Starting bands and frequencies (MHz). Change them here if you like.
BANDS="('2m','146.520'), ('10m','28.400'), ('15m','21.300'),
    ('20m','14.200'), ('40m','7.200'), ('80m','3.800')"

# Newer MariaDB versions name the client "mariadb", older ones "mysql".
sql() {
    if command -v mariadb > /dev/null; then mariadb "$@"; else mysql "$@"; fi
}

stop() { echo "Stopped: $*" >&2; exit 1; }

# If a step fails, remove only what this run created.
made_database=no made_user=no made_target=no finished=no
undo() {
    [ "$finished" = yes ] && return
    [ "$made_target" = yes ] && rm -rf -- "$TARGET"
    [ "$made_user" = yes ] && sql -e "DROP USER '$DB_USER'@'localhost'"
    [ "$made_database" = yes ] && sql -e "DROP DATABASE $DATABASE"
    echo "Nothing was installed." >&2
}
trap undo EXIT
trap 'echo "This step failed: $BASH_COMMAND" >&2' ERR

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
[ ! -e "$TARGET" ] || stop "$TARGET already exists."
[ -d "$(dirname "$TARGET")" ] || [ "$TARGET" = /var/www/html/logbook ] \
    || stop "$(dirname "$TARGET") does not exist."
if mysql_installed; then
    stop "MySQL is installed, and this script sets up MariaDB, which conflicts with it."
fi
if command -v ss > /dev/null; then
    port80=$(ss -Hltnp 'sport = :80')
    if [ -n "$port80" ] && [[ $port80 != *apache2* && $port80 != *httpd* ]]; then
        stop "another web server is already using port 80, so Apache can't start: $port80"
    fi
fi
for file in "${FILES[@]}" install/create_tables install/countries.sql; do
    [ -e "$SOURCE/$file" ] || stop "$SOURCE/$file is missing. Copy the whole folder again."
done

# ---- Questions
read -rp "Your callsign: " callsign
callsign=${callsign^^}
[[ $callsign =~ ^[A-Z0-9/]{3,15}$ ]] || stop "a callsign can only have letters, digits and /."
read -rp "Logbook username (1 to 11 letters or digits): " username
[[ $username =~ ^[A-Za-z0-9]{1,11}$ && $username != 0 ]] || stop "that username can't be used."
read -rsp "Logbook password (6 to 20 characters): " password; echo
[[ ${#password} -ge 6 && ${#password} -le 20 ]] || stop "the password must have 6 to 20 characters."
read -rsp "Same password again: " again; echo
[ "$password" = "$again" ] || stop "the passwords don't match."

server=$(hostname)
read -rp "Server name or address people will use to open the logbook [$server]: " answer
server=${answer:-$server}
[[ $server =~ ^[A-Za-z0-9.-]+$ ]] || stop "enter only the name or address, such as myserver or 192.168.1.10."

# ---- Software
echo "Installing Apache, PHP and MariaDB (anything already installed is kept)..."
if [ $system = debian ]; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y "${packages[@]}"
else
    dnf install -y "${packages[@]}"
fi
php -r 'exit(PHP_VERSION_ID >= 70200 && extension_loaded("mysqli") ? 0 : 1);' \
    || stop "PHP 7.2 or newer with mysqli is needed."
systemctl enable --now mariadb "$apache"

# ---- Database
if ! sql -e "SELECT 1" > /dev/null 2>&1; then
    read -rsp "MariaDB root password: " MYSQL_PWD; echo
    export MYSQL_PWD
    sql -e "SELECT 1" > /dev/null || stop "can't log in to MariaDB as root."
fi
[ -z "$(sql -Ne "SHOW DATABASES LIKE '$DATABASE'")" ] || stop "a database named $DATABASE already exists."
[ -z "$(sql -Ne "SELECT User FROM mysql.user WHERE User='$DB_USER' AND Host='localhost'")" ] \
    || stop "a database user named $DB_USER already exists."

echo "Creating the database..."
db_password=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
password_md5=$(printf %s "$password" | md5sum | cut -d' ' -f1)
sql -e "CREATE DATABASE $DATABASE"
made_database=yes
sql <<< "CREATE USER '$DB_USER'@'localhost' IDENTIFIED BY '$db_password';"
made_user=yes
sql -e "GRANT ALL ON $DATABASE.* TO '$DB_USER'@'localhost'"
# The sample login in create_tables is left out.
grep -v '^INSERT INTO users' "$SOURCE/install/create_tables" | sql "$DATABASE"
sql "$DATABASE" < "$SOURCE/install/countries.sql"
sql "$DATABASE" <<< "INSERT INTO bands (band, frequency) VALUES $BANDS;
    INSERT INTO users (username, password) VALUES ('$username', '$password_md5');"

# ---- Web files
echo "Copying the site to $TARGET..."
mkdir -p "$TARGET"
made_target=yes
for file in "${FILES[@]}"; do
    cp -r "$SOURCE/$file" "$TARGET/"
done
sed -i -e "s|^\$callsign = .*|\$callsign = '$callsign';|" \
    -e "s|^\$user_name = .*|\$user_name = '$DB_USER';|" \
    -e "s|^\$pass_word = .*|\$pass_word = '$db_password';|" \
    -e "s|^\$database_name = .*|\$database_name = '$DATABASE';|" "$TARGET/config.php"
chown -R root:root "$TARGET"
chmod -R u=rwX,go=rX "$TARGET"
# config.php holds the database password, so only Apache and PHP may read it.
chown "root:$web_group" "$TARGET/config.php"
chmod 640 "$TARGET/config.php"
if command -v restorecon > /dev/null; then restorecon -R "$TARGET"; fi

php -l "$TARGET/config.php" > /dev/null || stop "config.php was not written correctly."
if systemctl cat php-fpm > /dev/null 2>&1; then systemctl restart php-fpm; fi
systemctl restart "$apache"
finished=yes

# ---- Result
echo
echo "The logbook is installed in $TARGET."
if [[ $TARGET == /var/www/html/* ]]; then
    page=${TARGET#/var/www/html/}/
    if curl -sL --max-time 10 "http://localhost/$page" | grep -q "Quick Search"; then
        echo "The login page works. Open http://$server/$page and log in as $username."
    else
        echo "The login page did not answer at http://localhost/$page"
        echo "Look in $logs for the reason."
    fi
fi
