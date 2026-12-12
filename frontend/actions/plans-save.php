<?php

require __DIR__ . '/../includes/auth.php';
require_role('admin', '../');
require __DIR__ . '/../backend/config/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ../admin/plans.php');
    exit;
}

try {
    $pdo = getDbConnection();
    $pdo->beginTransaction();
    $stmt = $pdo->prepare('UPDATE membership_plan SET price = :price WHERE plan_id = :id');
    foreach (($_POST['prices'] ?? []) as $id => $price) {
        if (!is_numeric($price) || (float) $price < 0) {
            throw new RuntimeException('Prices must be zero or more.');
        }
        $stmt->execute([':price' => $price, ':id' => (int) $id]);
    }
    $pdo->commit();
    header('Location: ../admin/plans.php?saved=1');
} catch (Throwable $e) {
    if (isset($pdo) && $pdo->inTransaction()) $pdo->rollBack();
    echo 'Could not save prices: ' . htmlspecialchars($e->getMessage());
}