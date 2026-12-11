<?php
$title = 'Kiosk';
$base = '';
require __DIR__ . '/includes/head.php';
?>
<body class="bg-body-tertiary">
<main class="min-vh-100 d-flex flex-column align-items-center justify-content-center p-3 text-center">
  <h1 class="display-1 fw-light mb-4">Welcome!</h1>
  <form class="input-group input-group-lg w-100" style="max-width:42rem" action="kiosk-welcome.php" role="search">
    <input type="search" class="form-control" name="name" placeholder="Enter your name" aria-label="Enter your name" autocomplete="off" autofocus required>
    <button class="btn btn-primary px-4" type="submit">Search</button>
  </form>
</main>
<?php require __DIR__ . '/includes/scripts.php'; ?>
