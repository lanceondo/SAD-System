<?php

header('Content-Type: application/json');

require_once __DIR__ . '/../config/db.php';

try {
    $pdo = getDbConnection();
    $info = $pdo->query("SELECT current_database() AS db, current_user AS role_name")->fetch();

    echo json_encode([
        'status'   => 'ok',
        'message'  => 'Connected to PostgreSQL',
        'database' => $info['db'],
        'user'     => $info['role_name'],
    ], JSON_PRETTY_PRINT);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode([
        'status'  => 'error',
        'message' => $e->getMessage(),
    ], JSON_PRETTY_PRINT);
}