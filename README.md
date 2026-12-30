About this version
==================

This is a modified version of [hamradio-logbook](https://github.com/mblankleder/hamradio-logbook)
by mblankleder (CX6CAU), who wrote the original and no longer maintains it.
The changes in this version:

- Runs on current PHP (7.2 and newer), using mysqli instead of the removed mysql functions.
- Form input is passed to the database as query parameters, and output is escaped.
- Pages that need a login no longer send their content to visitors who are not logged in.
- Repeated page code moved into shared files.
- Database setup fixes: added the band frequency column and widened the mode column.
- Added install scripts for Ubuntu, Debian, Raspberry Pi OS, Rocky Linux and relatives, and macOS.

Still open: saving changes on the edit page, the stats page, and stronger password
storage (passwords are plain MD5). Use it on a private network, not the public internet.

`logbook.php`, `logbook-new.php`, `editar.php`, `guardar.php`, `editQso.php`,
`editQsoHtmlTableHeader.php` and `graphs.inc.php` are unchanged files from the
original that this version does not use. `graphs.inc.php` is by Gerd Tentler and has its own terms.

The original README follows, with the install steps updated.

BIG FAT WARNING
===============

I don't maintain this code anymore. It has many security flaws.

I left it here just in case someone finds it useful.

Use it at your own risk.

hamradio-logbook
================

Basic ham radio logbook

For log my contacts, I made my own logbook. 
It's writen in PHP and uses a MySQL database. 
My motivation came since I couldn't find a simple logbook.

Needs PHP 7.2 or newer with the mysqli extension (php-mysqlnd).

Install
-------

Copy this folder to the server (not into the web folder), open a terminal in it and run
the command for your system:

**Ubuntu, Debian, Raspberry Pi OS, or Rocky Linux, AlmaLinux and Red Hat 8 or 9**

    sudo bash install/install.sh

**Mac** (install [Homebrew](https://brew.sh) first, and don't use sudo)

    bash install/install-mac.sh

The script asks for your callsign, a login and your server's name. It then installs Apache,
PHP and MariaDB, creates the database and copies the site into the web folder. On Linux the
logbook opens at http://yourserver/logbook/ and on a Mac at http://yourmac:8080/logbook/.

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

TODO
- Fix update on search edit edit.
- Stats.
- Clean unused stuff.
- Finish the project.

 
