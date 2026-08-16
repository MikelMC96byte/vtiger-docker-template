FROM vtigercrm/vtigercrm-8.3.0:latest

# The official image starts with `./run.sh ${mysql_user} ${mysql_pass}`, which
# on first boot calls `/create_mysql_users.sh`. That script creates a MySQL
# superuser on `*.*` (WITH GRANT OPTION) and leaves `root` passwordless.
# We replace it with our own script that creates a dedicated `vtiger` user with
# full but exclusive access to the `vtiger` database only.

ENV VTIGER_DB_NAME=vtiger \
    VTIGER_DB_USER=vtiger \
    VTIGER_DB_PASS=change-me

COPY create_mysql_users.sh /create_mysql_users.sh
RUN chmod +x /create_mysql_users.sh
