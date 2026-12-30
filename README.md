Ham radio logbook
=================

A simple web logbook for ham radio contacts, written in PHP with a MySQL/MariaDB database.

This is a modified version of [hamradio-logbook](https://github.com/mblankleder/hamradio-logbook)
by Michel Blankleder (CX6CAU), who wrote the original. It has been changed since December 2026:

- Runs on current PHP (7.2 and newer), using mysqli instead of the removed mysql functions.
- Form input is passed to the database as query parameters, and output is escaped.
- Pages that need a login no longer send their content to visitors who are not logged in.
- Repeated page code moved into shared files, and unused files removed.
- Database setup fixes: added the band frequency column and widened the mode column.
- Contacts can be edited and deleted, and power and finish time are stored.
- Added the statistics page and a page to print the log.
- Passwords are stored with PHP's password_hash instead of plain MD5.
- Added install scripts for Ubuntu, Debian, Raspberry Pi OS, Rocky Linux and relatives, macOS and Windows.

Use it on a private network, not on the public internet.

License
-------

GNU Affero General Public License v3.0, the same as the original. See [LICENSE](LICENSE).

If you change the code and let other people use it, even only through a web server, you have to
offer them your version's source code under the same license. The link at the bottom of each
page does this: set `$source_url` in `config.php` to where your version can be downloaded.

js/jquery.js and js/jquery.autocomplete.js are by other authors, under the MIT and GPL licenses.

Install
-------

Copy this folder to the server (not into the web folder), open a terminal in it and run
the command for your system:

**Ubuntu, Debian, Raspberry Pi OS, or Rocky Linux, AlmaLinux and Red Hat 8 or 9**

    sudo bash install/install.sh

**Mac** (install [Homebrew](https://brew.sh) first, and don't use sudo)

    bash install/install-mac.sh

**Windows 10 or 11** (install [XAMPP](https://www.apachefriends.org) first)

Unzip this folder on the PC, start Apache and MySQL in the XAMPP Control Panel, then double-click
`install\install-windows.bat`.

The Linux script has been used on Rocky Linux 8 and tested on Ubuntu 24.04. The others have not
been tried on a real system yet, so please report any problem.

The script asks for your callsign, a login and your server's name. On Linux and Mac it installs
Apache, PHP and MariaDB. It then creates the database and copies the site into the web folder. The logbook
opens at http://yourserver/logbook/, or on a Mac at http://yourmac:8080/logbook/.

To do it by hand instead:

1 - Create the database:
    mysql> create database logbook;

2 - Create the tables using the "create_tables" and script under the install directory.

3 - Create and populate the countries table:
    mysql -u[user] -p[password] logbook < install/countries.sql

4 - Grants on MySQL
    grant all on logbook.* to 'michel'@'localhost' identified by 'testpass';

5 - Copy all the files to you Apache document root or wherever you've configured your webserver


6 - Configure config.php files according to your needs.

Upgrade
-------

If your database was made before December 30, 2026, or with the original project's script, back it up,
run install/upgrade.sql on it (the command is at the top of that file) and copy the new files over the old ones.
Keep your own config.php settings.
