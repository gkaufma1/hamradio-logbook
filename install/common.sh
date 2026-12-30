# Shared by install.sh (Linux) and install-mac.sh. Not run on its own.
# Keep this working in bash 3.2, the version that comes with macOS.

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
undo_extra() { :; }
undo() {
    [ "$finished" = yes ] && return
    [ "$made_target" = yes ] && rm -rf -- "$TARGET"
    [ "$made_user" = yes ] && sql -e "DROP USER '$DB_USER'@'localhost'"
    [ "$made_database" = yes ] && sql -e "DROP DATABASE $DATABASE"
    undo_extra
    echo "Nothing was installed." >&2
}
trap undo EXIT
trap 'echo "This step failed: $BASH_COMMAND" >&2' ERR

check_files() {
    local file
    [ ! -e "$TARGET" ] || stop "$TARGET already exists."
    for file in "${FILES[@]}" install/create_tables install/countries.sql; do
        [ -e "$SOURCE/$file" ] || stop "$SOURCE/$file is missing. Copy the whole folder again."
    done
}

ask_questions() {
    local again answer
    read -rp "Your callsign: " callsign
    callsign=$(printf %s "$callsign" | tr '[:lower:]' '[:upper:]')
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
}

check_php() {
    php -r 'exit(PHP_VERSION_ID >= 70200 && extension_loaded("mysqli") ? 0 : 1);' \
        || stop "PHP 7.2 or newer with mysqli is needed."
}

create_database() {
    local password_md5
    [ -z "$(sql -Ne "SHOW DATABASES LIKE '$DATABASE'")" ] || stop "a database named $DATABASE already exists."
    [ -z "$(sql -Ne "SELECT User FROM mysql.user WHERE User='$DB_USER' AND Host='localhost'")" ] \
        || stop "a database user named $DB_USER already exists."

    echo "Creating the database..."
    db_password=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
    password_md5=$(printf %s "$password" | php -r 'echo md5(stream_get_contents(STDIN));')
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
}

# Copy the site and write the settings into its config.php.
copy_site() {
    local file
    echo "Copying the site to $TARGET..."
    mkdir -p "$TARGET"
    made_target=yes
    for file in "${FILES[@]}"; do
        cp -r "$SOURCE/$file" "$TARGET/"
    done
    chmod -R u=rwX,go=rX "$TARGET"
    # config.php holds the database password, so other users may not read it.
    chmod 600 "$TARGET/config.php"
    sed -e "s|^\$callsign = .*|\$callsign = '$callsign';|" \
        -e "s|^\$user_name = .*|\$user_name = '$DB_USER';|" \
        -e "s|^\$pass_word = .*|\$pass_word = '$db_password';|" \
        -e "s|^\$database_name = .*|\$database_name = '$DATABASE';|" \
        "$SOURCE/config.php" > "$TARGET/config.php"
    php -l "$TARGET/config.php" > /dev/null || stop "config.php was not written correctly."
}

# Usage: show_result <host and port to test> <address to show> <log files>
show_result() {
    echo
    echo "The logbook is installed in $TARGET."
    if curl -sL --retry 5 --retry-connrefused --max-time 20 "http://$1" | grep "Quick Search" > /dev/null; then
        echo "The login page works. Open http://$2 and log in as $username."
    else
        echo "The login page did not answer at http://$1"
        echo "Look in $3 for the reason."
    fi
}
