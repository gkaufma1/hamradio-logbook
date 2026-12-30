-- Brings an older logbook database up to date: adds power and finish time, room
-- for strong password hashes, and the two columns the original script got wrong.
-- Safe to run more than once. Needs MariaDB. On Linux:
--
--   sudo mysql logbook < install/upgrade.sql

ALTER TABLE qso
    MODIFY mode varchar(10) DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS date_endTime datetime DEFAULT NULL AFTER date_startTime,
    ADD COLUMN IF NOT EXISTS power varchar(4) DEFAULT NULL AFTER frequency;

ALTER TABLE bands ADD COLUMN IF NOT EXISTS frequency varchar(15) NOT NULL DEFAULT '';

ALTER TABLE users MODIFY password varchar(255) NOT NULL DEFAULT '';
