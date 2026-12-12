<?php

function getDbConnection()
{
    $primaryHost  = getenv('DB_HOST') ?: 'db';
    $fallbackHost = getenv('DB_FALLBACK_HOST') ?: 'db_standby';
    $port         = getenv('DB_PORT') ?: '5432';
    $dbname       = getenv('POSTGRES_DB') ?: 'gym_db';
    $user         = getenv('APP_DB_USER') ?: 'gym_app_user';
    $password     = getenv('APP_DB_PASSWORD') ?: 'gym_app_pass';

    $options = [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_TIMEOUT            => 3,
    ];

    try {
        return new PDO("pgsql:host=$primaryHost;port=$port;dbname=$dbname", $user, $password, $options);
    } catch (PDOException $e) {
        return new PDO("pgsql:host=$fallbackHost;port=$port;dbname=$dbname", $user, $password, $options);
    }
}