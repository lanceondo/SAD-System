<?php
$title = 'Log in';
$base = '';
require __DIR__ . '/includes/head.php';
?>
<body class="bg-body-tertiary">
<main class="min-vh-100 d-flex align-items-center justify-content-center p-3">
  <div class="card shadow border-0 rounded-4 w-100" style="max-width:26rem">
    <div class="card-body p-4 p-sm-5">
      <h1 class="h4 text-center mb-4">Log in</h1>
      <form action="admin/dashboard.php">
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
