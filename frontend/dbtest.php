<?php
require __DIR__ . '/backend/config/db.php';
ini_set('display_errors', '1');
header('Content-Type: text/plain');

echo "db.php file used: " . realpath(__DIR__ . '/backend/config/db.php') . "\n\n";
try {
    $pdo = getDbConnection();
    echo "Version : " . $pdo->query('SELECT version()')->fetchColumn() . "\n";
    echo "Server  : " . $pdo->query('SELECT inet_server_addr()')->fetchColumn()
       . ":" . $pdo->query('SELECT inet_server_port()')->fetchColumn() . "\n";
    echo "Members : " . $pdo->query('SELECT COUNT(*) FROM member')->fetchColumn() . "\n";
} catch (Throwable $e) {
    echo "ERROR: " . $e->getMessage() . "\n";
}