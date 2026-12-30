#!/bin/bash
# Install the ham radio logbook (Apache, PHP, MariaDB) on Rocky Linux 8 or 9,
# or a close relative such as AlmaLinux or Red Hat Enterprise Linux.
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

stop() { echo "Stopped: $*" >&2; exit 1; }

# If a step fails, remove only what this run created.
made_database=no made_user=no made_target=no finished=no
undo() {
    [ "$finished" = yes ] && return
    [ "$made_target" = yes ] && rm -rf -- "$TARGET"
    [ "$made_user" = yes ] && mysql -e "DROP USER '$DB_USER'@'localhost'"
    [ "$made_database" = yes ] && mysql -e "DROP DATABASE $DATABASE"
    echo "Nothing was installed." >&2
}
trap undo EXIT

# ---- Checks before anything is changed
[ "$(id -u)" = 0 ] || stop "run this with sudo."
command -v dnf > /dev/null || stop "this script is for Rocky Linux and its relatives (dnf was not found)."
[[ $TARGET == /*/* ]] || stop "the web folder must be a full path, such as /var/www/html/logbook."
[ ! -e "$TARGET" ] || stop "$TARGET already exists."
[ -d "$(dirname "$TARGET")" ] || [ "$TARGET" = /var/www/html/logbook ] \
    || stop "$(dirname "$TARGET") does not exist."
if rpm -q mysql-server > /dev/null 2>&1; then
    stop "MySQL is installed, and this script sets up MariaDB, which conflicts with it."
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
dnf install -y httpd php php-mysqlnd mariadb-server
php -r 'exit(PHP_VERSION_ID >= 70200 && extension_loaded("mysqli") ? 0 : 1);' \
    || stop "PHP 7.2 or newer with mysqli is needed."
systemctl enable --now mariadb httpd

# ---- Database
if ! mysql -e "SELECT 1" > /dev/null 2>&1; then
    read -rsp "MariaDB root password: " MYSQL_PWD; echo
    export MYSQL_PWD
    mysql -e "SELECT 1" > /dev/null || stop "can't log in to MariaDB as root."
fi
[ -z "$(mysql -Ne "SHOW DATABASES LIKE '$DATABASE'")" ] || stop "a database named $DATABASE already exists."
[ -z "$(mysql -Ne "SELECT User FROM mysql.user WHERE User='$DB_USER' AND Host='localhost'")" ] \
    || stop "a database user named $DB_USER already exists."

echo "Creating the database..."
db_password=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
password_md5=$(printf %s "$password" | md5sum | cut -d' ' -f1)
mysql -e "CREATE DATABASE $DATABASE"
made_database=yes
mysql <<< "CREATE USER '$DB_USER'@'localhost' IDENTIFIED BY '$db_password';"
made_user=yes
mysql -e "GRANT ALL ON $DATABASE.* TO '$DB_USER'@'localhost'"
# The sample login in create_tables is left out.
grep -v '^INSERT INTO users' "$SOURCE/install/create_tables" | mysql "$DATABASE"
mysql "$DATABASE" < "$SOURCE/install/countries.sql"
mysql "$DATABASE" <<< "INSERT INTO bands (band, frequency) VALUES $BANDS;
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
chown root:apache "$TARGET/config.php"
chmod 640 "$TARGET/config.php"
if command -v restorecon > /dev/null; then restorecon -R "$TARGET"; fi

php -l "$TARGET/config.php" > /dev/null || stop "config.php was not written correctly."
if systemctl cat php-fpm > /dev/null 2>&1; then systemctl restart php-fpm; fi
systemctl restart httpd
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
        echo "Look in /var/log/httpd/error_log and /var/log/php-fpm/www-error.log for the reason."
    fi
fi
