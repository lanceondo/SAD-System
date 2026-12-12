<?php
require __DIR__ . '/../includes/auth.php';
require __DIR__ . '/../backend/config/db.php';
require_role('staff', '../');

$memberId = (int) ($_POST['member_id'] ?? 0);

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ../staff/member-profile.php?id=' . $memberId);
    exit;
}

$method = in_array($_POST['method'] ?? '', ['Cash', 'Online'], true) ? $_POST['method'] : 'Cash';

try {
    $pdo = getDbConnection();
    $stmt = $pdo->prepare('CALL sp_record_payment(:member, :staff, :plan, :method)');
    $stmt->execute([
        ':member' => $memberId,
        ':staff'  => (int) $_SESSION['user_id'],
        ':plan'   => $_POST['plan'] ?? '',
        ':method' => $method,
    ]);
    header('Location: ../staff/member-profile.php?id=' . $memberId . '&paid=1');
} catch (PDOException $e) {
    echo 'Could not record payment: ' . htmlspecialchars($e->getMessage());
}