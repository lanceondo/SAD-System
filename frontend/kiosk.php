<?php
session_start();

$title = 'Kiosk';
$base = '';
require __DIR__ . '/backend/config/db.php';

// Photo of the member who just checked in or out (set once by kiosk-action.php)
$photo = 'assets/img/avatar.svg';
$mid   = (int) ($_SESSION['kiosk_photo_id'] ?? 0);
unset($_SESSION['kiosk_photo_id']);
if ($mid > 0 && in_array($_GET['msg'] ?? '', ['in', 'out'], true)) {
    try {
        $st = getDbConnection('kiosk')->prepare('SELECT photo_path FROM fn_kiosk_member_info(:id)');
        $st->execute([':id' => $mid]);
        $p = $st->fetchColumn();
        if ($p) $photo = $p;
    } catch (PDOException $e) {
        // keep the default avatar
    }
}

$messages = [
    'notfound' => ['warning', 'We could not find that name. Please ask the front desk.'],
    'error'    => ['danger',  'Something went wrong. Please ask the front desk.'],
];
$note = $messages[$_GET['msg'] ?? ''] ?? null;

$done  = $_GET['msg'] ?? '';
$who   = trim($_GET['name'] ?? '');
$popup = null;
if ($done === 'in')  $popup = ['Checked in', 'Enjoy your workout!'];
if ($done === 'out') $popup = ['Checked out', 'See you next time!'];

require __DIR__ . '/includes/head.php';
?>

<body class="bg-dark text-dark">
  <main class="min-vh-100 d-flex flex-column align-items-center justify-content-center p-3 text-center">

    <p class="text-uppercase fw-semibold text-warning small mb-2" style="letter-spacing:.2em">
      WELCOME!
    </p>

    <h1 class="display-1 fw-bold mb-2">SOUTH GYM</h1>
    <p class="lead text-secondary mb-5">Enter your name to check in.</p>

    <?php if ($note): ?>
      <div class="alert alert-<?= $note[0] ?> w-100" style="max-width:42rem"><?= htmlspecialchars($note[1]) ?></div>
    <?php endif; ?>

    <form class="w-100" style="max-width:42rem" action="kiosk-welcome.php" method="get" role="search">
      <div class="input-group input-group-lg shadow">
        <input
          type="search"
          class="form-control border-0"
          name="name"
          placeholder="Your name"
          aria-label="Your name"
          autocomplete="off"
          autofocus
          required>
        <button class="btn btn-warning fw-semibold px-4" type="submit">Check In</button>
      </div>
    </form>
    <p class="text-secondary small mt-4 mb-0">
      Can't find your name? Please ask the front desk.
    </p>

  </main>

  <?php if ($popup): ?>
    <div class="modal fade" id="doneModal" tabindex="-1" aria-hidden="true">
      <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content text-center p-4">
          <img src="<?= htmlspecialchars($photo) ?>" alt="" class="rounded-circle border mx-auto mb-3 object-fit-cover" width="120" height="120">
          <p class="text-uppercase fw-semibold text-success mb-1"><?= $popup[0] ?></p>
          <h2 class="display-6 fw-bold mb-2"><?= htmlspecialchars($who) ?></h2>
          <p class="fs-5 mb-0"><?= $popup[1] ?></p>
        </div>
      </div>
    </div>
  <?php endif; ?>

  <?php require __DIR__ . '/includes/scripts.php'; ?>

  <?php if ($popup): ?>
  <script>
    const modal = new bootstrap.Modal(document.getElementById('doneModal'));
    modal.show();
    setTimeout(() => modal.hide(), 3000);
    history.replaceState(null, '', 'kiosk.php'); // so a refresh doesn't show it again
  </script>
  <?php endif; ?>
</body>

</html>