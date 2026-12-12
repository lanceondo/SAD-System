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

    $next = (int) $pdo->query('SELECT COALESCE(MAX(member_id), 0) + 1 FROM member')->fetchColumn();
    $code = 'M-' . str_pad((string) $next, 4, '0', STR_PAD_LEFT);

    $stmt = $pdo->prepare('CALL sp_create_member(:staff, :code, :first, :last, :phone, :email, :address)');
    $stmt->execute([
        ':staff'   => current_staff_id($pdo),
        ':code'    => $code,
        ':first'   => $first,
        ':last'    => $last,
        ':phone'   => $phone,
        ':email'   => $email,
        ':address' => $_POST['address'] ?? '',
    ]);

    header('Location: ' . $back);
    exit;
} catch (PDOException $e) {
    echo 'Could not save member: ' . htmlspecialchars($e->getMessage());
}
