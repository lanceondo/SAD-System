<?php
require __DIR__ . '/includes/auth.php';
require __DIR__ . '/backend/config/db.php';

if (($_SESSION['role'] ?? '') === 'staff') {
    try {
        $pdo = getDbConnection();
        $log = $pdo->prepare('CALL sp_log_logout(:id)');
        $log->execute([':id' => (int) $_SESSION['user_id']]);
    } catch (PDOException $e) {
        // logging out should never fail because of this
    }
}

$_SESSION = [];
session_destroy();
header('Location: login.php');