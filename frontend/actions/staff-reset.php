<?php

require __DIR__ . '/../includes/auth.php';
require_role('admin', '../');
require __DIR__ . '/../backend/config/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ../admin/staffs.php');
    exit;
}

$id   = (int) ($_POST['staff_id'] ?? 0);
$pass = $_POST['password'] ?? '';

try {
    if ($id < 1 || strlen($pass) < 6) {
        throw new RuntimeException('The new password needs at least 6 characters.');
    }
    $pdo = getDbConnection();
    $stmt = $pdo->prepare('UPDATE staff SET password = :pass WHERE staff_id = :id');
    $stmt->execute([':pass' => password_hash($pass, PASSWORD_DEFAULT), ':id' => $id]);
    header('Location: ../admin/staffs.php?msg=reset');
} catch (PDOException $e) {
    echo 'Could not reset password: ' . htmlspecialchars($e->getMessage());
} catch (RuntimeException $e) {
    echo htmlspecialchars($e->getMessage());
}