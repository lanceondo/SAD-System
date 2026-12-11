<?php

function getDbConnection()
{
    $host = 'db';
    $port = '5432';
    $dbname = 'gym_db';
    $user = 'gym_admin';
    $password = 'gym_admin_pass';

    $dsn = "pgsql:host=$host;port=$port;dbname=$dbname";

    $pdo = new PDO($dsn, $user, $password, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    ]);

    return $pdo;
}