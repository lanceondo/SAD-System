<?php

require_once __DIR__ . '/config/db.php';

try {
    $pdo = getDbConnection();
    $info = $pdo->query("SELECT current_database() AS db, current_user AS role_name, version() AS ver")->fetch();

    echo "Connected to PostgreSQL!<br>";
    echo "Database: " . $info['db'] . "<br>";
    echo "User: " . $info['role_name'] . "<br>";
    echo "Version: " . $info['ver'];
} catch (PDOException $e) {
    echo "Database connection failed: " . $e->getMessage();
}

