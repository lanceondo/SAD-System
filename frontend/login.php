<?php
require __DIR__ . '/includes/auth.php';
require __DIR__ . '/backend/config/db.php';

if (isset($_SESSION['role'])) {
    header('Location: ' . $_SESSION['role'] . '/dashboard.php');
    exit;
}

$error = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $user = strtolower(trim($_POST['username'] ?? ''));
    $pass = (string) ($_POST['password'] ?? '');

    try {
        $pdo = getDbConnection();
        $account = null;

        foreach (['admin' => 'admin_id', 'staff' => 'staff_id'] as $table => $idCol) {
            $stmt = $pdo->prepare(
                "SELECT $idCol AS id, first_name, last_name, password
                 FROM $table
                 WHERE LOWER(username) = :u AND account_status = 'Active'"
            );
            $stmt->execute([':u' => $user]);
            $row = $stmt->fetch();
            if ($row) {
                $account = $row + ['role' => $table, 'idCol' => $idCol];
                break;
            }
        }

        $ok = false;
        if ($account) {
            $stored = (string) $account['password'];
            if (password_verify($pass, $stored)) {
                $ok = true;
            } elseif (strncmp($stored, '$2y$', 4) !== 0 && hash_equals($stored, $pass)) {
                // old plain-text password: accept it once, then scramble it
                $ok = true;
                $upd = $pdo->prepare("UPDATE {$account['role']} SET password = :p WHERE {$account['idCol']} = :id");
                $upd->execute([':p' => password_hash($pass, PASSWORD_DEFAULT), ':id' => $account['id']]);
            }
        }

        if ($ok) {
            session_regenerate_id(true);
            $_SESSION['role']    = $account['role'];
            $_SESSION['user_id'] = (int) $account['id'];
            $_SESSION['name']    = $account['first_name'] . ' ' . $account['last_name'];

            if ($account['role'] === 'staff') {
                $log = $pdo->prepare("INSERT INTO activity_log (staff_id, activity_type, description) VALUES (:id, 'LOGIN', 'Logged in')");
                $log->execute([':id' => $account['id']]);
            }

            header('Location: ' . $account['role'] . '/dashboard.php');
            exit;
        }

        $error = 'Wrong username or password.';
    } catch (PDOException $e) {
        $error = 'Could not reach the database. Please try again.';
    }
}

$title = 'Log in';
$base = '';
require __DIR__ . '/includes/head.php';
?>
<body class="bg-body-tertiary">
<main class="min-vh-100 d-flex align-items-center justify-content-center p-3">
  <div class="card shadow border-0 rounded-4 w-100" style="max-width:26rem">
    <div class="card-body p-4 p-sm-5">
      <h1 class="h4 text-center mb-4">Log in</h1>
      <?php if ($error): ?>
        <div class="alert alert-danger"><?= htmlspecialchars($error) ?></div>
      <?php endif; ?>
      <form action="login.php" method="post">
        <div class="mb-3"><label class="form-label" for="username">Username</label>
          <input class="form-control form-control-lg" id="username" name="username" autocomplete="username" required></div>
        <div class="mb-3"><label class="form-label" for="password">Password</label>
          <input class="form-control form-control-lg" id="password" name="password" type="password" autocomplete="current-password" required></div>
        <button class="btn btn-primary btn-lg w-100 mt-2" type="submit">Log in</button>
        <p class="form-text text-center mt-3 mb-0">Forgot your password? Ask an admin to reset it.</p>
      </form>
    </div>
  </div>
</main>
<?php require __DIR__ . '/includes/scripts.php'; ?>