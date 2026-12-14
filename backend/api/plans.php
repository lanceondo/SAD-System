<?php

header('Content-Type: application/json');

require_once __DIR__ . '/../config/db.php';

try {
    $pdo = getDbConnection();
    $plans = $pdo->query('SELECT * FROM fn_get_plans()')->fetchAll();

    echo json_encode([
        'status' => 'ok',
        'data'   => $plans,
    ], JSON_PRETTY_PRINT);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode([
        'status'  => 'error',
        'message' => $e->getMessage(),
    ], JSON_PRETTY_PRINT);
}