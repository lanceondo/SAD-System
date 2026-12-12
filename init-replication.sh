set -e

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    ALTER USER "$POSTGRES_USER" WITH REPLICATION;
EOSQL

echo "host replication $POSTGRES_USER 172.16.0.0/12 scram-sha-256" >> "$PGDATA/pg_hba.conf"