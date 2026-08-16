#!/bin/bash
#
# Replaces the official vtigercrm `create_mysql_users.sh`.
#
# On first boot (empty MySQL volume) this script:
#   1. Creates the application database (default: `vtiger`).
#   2. Creates the application user (default: `vtiger`) with the password from
#      $VTIGER_DB_PASS, bound to loopback only (`localhost` and `127.0.0.1`).
#   3. Grants the user FULL access ONLY on the application database, never on
#      `*.*`.
#   4. Optionally sets a password for MySQL `root` from $MYSQL_ROOT_PASSWORD.
#
# The application and the database live in the same container, so the app user
# does not need (and must not have) access from any other host.

set -e

VTIGER_DB_NAME="${VTIGER_DB_NAME:-vtiger}"
VTIGER_DB_USER="${VTIGER_DB_USER:-vtiger}"
VTIGER_DB_PASS="${VTIGER_DB_PASS:-}"
MYSQL_ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-}"

# The app connects to MySQL through the Unix socket (`localhost`) and, in some
# setups, over TCP loopback (`127.0.0.1`). Both are covered here.
APP_HOSTS=("localhost" "127.0.0.1")

if [ -z "$VTIGER_DB_PASS" ]; then
    echo "=> ERROR: VTIGER_DB_PASS is required to create the '${VTIGER_DB_USER}' user."
    exit 1
fi

echo "=> Starting MySQL to prepare the database..."
/usr/bin/mysqld_safe > /dev/null 2>&1 &

RET=1
while [ "$RET" -ne 0 ]; do
    echo "=> Waiting for MySQL to start..."
    sleep 5
    mysql -uroot -e "status" > /dev/null 2>&1
    RET=$?
done

echo "=> Creating database '${VTIGER_DB_NAME}'"
mysql -uroot -e "CREATE DATABASE IF NOT EXISTS \`${VTIGER_DB_NAME}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

for host in "${APP_HOSTS[@]}"; do
    echo "=> Creating user '${VTIGER_DB_USER}'@'${host}'"
    mysql -uroot -e "CREATE USER IF NOT EXISTS '${VTIGER_DB_USER}'@'${host}' IDENTIFIED BY '${VTIGER_DB_PASS}';"
    mysql -uroot -e "ALTER USER '${VTIGER_DB_USER}'@'${host}' IDENTIFIED BY '${VTIGER_DB_PASS}';"

    echo "=> Granting FULL access on '${VTIGER_DB_NAME}.*' ONLY to '${VTIGER_DB_USER}'@'${host}'"
    mysql -uroot -e "GRANT ALL PRIVILEGES ON \`${VTIGER_DB_NAME}\`.* TO '${VTIGER_DB_USER}'@'${host}';"
done

mysql -uroot -e "FLUSH PRIVILEGES;"

if [ -n "$MYSQL_ROOT_PASSWORD" ]; then
    echo "=> Setting MySQL root password"
    mysql -uroot -e "ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';"
    mysqladmin -uroot -p"${MYSQL_ROOT_PASSWORD}" shutdown
else
    mysqladmin -uroot shutdown
fi

echo "=> Done. Database '${VTIGER_DB_NAME}' and user '${VTIGER_DB_USER}' ready."
