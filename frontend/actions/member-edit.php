<?php
require __DIR__ . '/../includes/auth.php';
require __DIR__ . '/../backend/config/db.php';
require_login('../');

$back = $_SERVER['HTTP_REFERER'] ?? '../admin/members.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ' . $back);
    exit;
}

$parts = preg_split('/\s+/', trim($_POST['name'] ?? ''));
$last  = count($parts) > 1 ? array_pop($parts) : '-';
$first = implode(' ', $parts);

$phone = trim($_POST['phone'] ?? '') ?: '-';
$email = trim($_POST['email'] ?? '') ?: '-';

try {
    $pdo = getDbConnection();
    $stmt = $pdo->prepare('CALL sp_update_member(:id, :staff, :first, :last, :phone, :email, :address)');
    $stmt->execute([
        ':id'      => (int) ($_POST['member_id'] ?? 0),
        ':staff'   => current_staff_id($pdo),
        ':first'   => $first,
        ':last'    => $last,
        ':phone'   => $phone,
        ':email'   => $email,
        ':address' => $_POST['address'] ?? '',
    ]);
    header('Location: ' . $back);
} catch (PDOException $e) {
    echo 'Could not update member: ' . htmlspecialchars($e->getMessage());
}