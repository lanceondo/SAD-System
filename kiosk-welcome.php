<?php
$title = 'Kiosk';
$base = '';
require __DIR__ . '/includes/head.php';
?>
<body class="bg-body-tertiary">
<main class="min-vh-100 d-flex align-items-center p-3">
  <div class="container" style="max-width:56rem">
    <div class="row g-4 align-items-center mb-5">
      <div class="col-12 col-md order-2 order-md-1">
        <h1 class="display-6 mb-4">Welcome, Name.</h1>
        <p class="fs-5 mb-2">You still have <strong class="fs-3">12</strong> days left on your gym membership.</p>
        <p class="fs-5 mb-0">You&rsquo;ll expire on <strong class="fs-4">12-23-2026</strong></p>
      </div>
      <div class="col-12 col-md-auto order-1 order-md-2 text-center">
        <img src="assets/img/avatar.svg" alt="Member photo" class="rounded-3 border" width="200" height="200">
      </div>
    </div>
    <div class="row g-3">
      <div class="col-12 col-sm-6"><a class="btn btn-primary w-100 py-5 display-6" href="kiosk.php">Log-in</a></div>
      <div class="col-12 col-sm-6"><a class="btn btn-outline-secondary w-100 py-5 display-6" href="kiosk.php">Log-out</a></div>
    </div>
  </div>
</main>
<?php require __DIR__ . '/includes/scripts.php'; ?>
