<?php

require __DIR__ . '/../includes/auth.php';
require_role('admin', '../');
require __DIR__ . '/../backend/config/db.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ../admin/staffs.php');
    exit;
}

$parts = preg_split('/\s+/', trim($_POST['name'] ?? ''));
$last  = count($parts) > 1 ? array_pop($parts) : '-';
$first = implode(' ', $parts);
$user  = strtolower(trim($_POST['username'] ?? ''));
$pass  = $_POST['password'] ?? '';

try {
    if ($first === '' || $user === '' || strlen($pass) < 6) {
        throw new RuntimeException('Name and username are required, and the password needs at least 6 characters.');
    }
    $pdo = getDbConnection();
    $stmt = $pdo->prepare(
        'INSERT INTO staff (admin_id, first_name, last_name, username, email, password)
         VALUES ((SELECT MIN(admin_id) FROM admin), :first, :last, :user, :email, :pass)'
    );
    $stmt->execute([
        ':first' => $first,
        ':last'  => $last,
        ':user'  => $user,
        ':email' => $user . '@gym.local',
        ':pass'  => password_hash($pass, PASSWORD_DEFAULT),
    ]);
    header('Location: ../admin/staffs.php?msg=added');
} catch (PDOException $e) {
    if ($e->getCode() === '23505') {
        header('Location: ../admin/staffs.php?msg=taken');
    } else {
        echo 'Could not add staff: ' . htmlspecialchars($e->getMessage());
    }
} catch (RuntimeException $e) {
    echo htmlspecialchars($e->getMessage());
}