<?php

header('Content-Type: application/json');

require_once __DIR__ . '/../config/db.php';

$method = $_SERVER['REQUEST_METHOD'];

try {
    $pdo = getDbConnection();

    if ($method === 'GET') {
        $search = $_GET['search'] ?? null;
        $stmt = $pdo->prepare('SELECT * FROM fn_get_members(:search)');
        $stmt->execute([':search' => $search]);

        echo json_encode([
            'status' => 'ok',
            'data'   => $stmt->fetchAll(),
        ], JSON_PRETTY_PRINT);
        exit;
    }

    if ($method === 'POST') {
        $body = json_decode(file_get_contents('php://input'), true) ?? [];

        $stmt = $pdo->prepare(
            'CALL sp_create_member(:staff_id, :member_code, :first_name, :last_name, :contact_number, :email, :address)'
        );
        $stmt->execute([
            ':staff_id'       => (int) ($body['staff_id'] ?? 1),
            ':member_code'    => (string) ($body['member_code'] ?? ''),
            ':first_name'     => (string) ($body['first_name'] ?? ''),
            ':last_name'      => (string) ($body['last_name'] ?? ''),
            ':contact_number' => (string) ($body['contact_number'] ?? ''),
            ':email'          => (string) ($body['email'] ?? ''),
            ':address'        => (string) ($body['address'] ?? ''),
        ]);

        http_response_code(201);
        echo json_encode([
            'status'  => 'ok',
            'message' => 'Member created successfully.',
        ], JSON_PRETTY_PRINT);
        exit;
    }

        if ($method === 'PUT') {
        $body = json_decode(file_get_contents('php://input'), true) ?? [];

        $stmt = $pdo->prepare(
            'CALL sp_update_member(:member_id, :staff_id, :first_name, :last_name, :contact_number, :email, :address)'
        );
        $stmt->execute([
            ':member_id'      => (int) ($body['member_id'] ?? 0),
            ':staff_id'       => (int) ($body['staff_id'] ?? 1),
            ':first_name'     => (string) ($body['first_name'] ?? ''),
            ':last_name'      => (string) ($body['last_name'] ?? ''),
            ':contact_number' => (string) ($body['contact_number'] ?? ''),
            ':email'          => (string) ($body['email'] ?? ''),
            ':address'        => (string) ($body['address'] ?? ''),
        ]);

        echo json_encode([
            'status'  => 'ok',
            'message' => 'Member updated successfully.',
        ], JSON_PRETTY_PRINT);
        exit;
    }

    if ($method === 'DELETE') {
        $body = json_decode(file_get_contents('php://input'), true) ?? [];
        $memberId = (int) ($body['member_id'] ?? ($_GET['id'] ?? 0));
        $staffId  = (int) ($body['staff_id'] ?? ($_GET['staff_id'] ?? 1));

        $stmt = $pdo->prepare('CALL sp_delete_member(:member_id, :staff_id)');
        $stmt->execute([
            ':member_id' => $memberId,
            ':staff_id'  => $staffId,
        ]);

        echo json_encode([
            'status'  => 'ok',
            'message' => 'Member deleted successfully.',
        ], JSON_PRETTY_PRINT);
        exit;
    }

    http_response_code(405);
    echo json_encode(['status' => 'error', 'message' => 'Method not allowed.']);
} catch (PDOException $e) {
    http_response_code(400);
    echo json_encode([
        'status'  => 'error',
        'message' => $e->getMessage(),
    ], JSON_PRETTY_PRINT);
}