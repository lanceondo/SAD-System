<?php
require __DIR__ . '/includes/auth.php';
require __DIR__ . '/backend/config/db.php';

if (isset($_SESSION['role'])) {
    header('Location: ' . $_SESSION['role'] . '/dashboard.php');
    exit;
}

$error = '';
if (isset($_GET['expired'])) {
    $error = 'You were logged out at midnight. Please log in again.';
} elseif (isset($_GET['archived'])) {
    $error = 'This account is no longer active. Please ask an admin.';
} elseif (isset($_GET['denied'])) {
    $error = "You don't have access to that page. Please log in with the right account.";
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $user = strtolower(trim($_POST['username'] ?? ''));
    $pass = (string) ($_POST['password'] ?? '');

    try {
        // The login page uses its own database account, which can only run the login functions
        $pdo = getDbConnection('login');

        $stmt = $pdo->prepare('SELECT * FROM fn_authenticate(:u)');
        $stmt->execute([':u' => $user]);
        $row = $stmt->fetch();
        $account = $row ? [
            'id' => $row['acct_id'], 'role' => $row['acct_role'],
            'first_name' => $row['acct_first_name'], 'last_name' => $row['acct_last_name'],
            'password' => $row['acct_password'],
        ] : null;

        $ok = false;
        if ($account) {
            $stored = (string) $account['password'];
            if (password_verify($pass, $stored)) {
                $ok = true;
            } elseif (strncmp($stored, '$2y$', 4) !== 0 && hash_equals($stored, $pass)) {
                // old plain-text password: accept it once, then scramble it
                $ok = true;
                $upd = $pdo->prepare('CALL sp_upgrade_password(:r, :id, :h)');
                $upd->execute([':r' => $account['role'], ':id' => $account['id'],
                               ':h' => password_hash($pass, PASSWORD_DEFAULT)]);
            }
        }

        if ($ok) {
            session_regenerate_id(true);
            $_SESSION['role']    = $account['role'];
            $_SESSION['user_id'] = (int) $account['id'];
            $_SESSION['name']    = $account['first_name'] . ' ' . $account['last_name'];
            $_SESSION['login_date'] = date('Y-m-d');

            if ($account['role'] === 'staff') {
                $log = $pdo->prepare('CALL sp_log_login(:id)');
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