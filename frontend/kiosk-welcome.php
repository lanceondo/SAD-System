<?php
$title = 'Kiosk';
$base = '';

require __DIR__ . '/backend/config/db.php';
$pdo = getDbConnection();

$id   = (int) ($_GET['id'] ?? 0);
$name = trim($_GET['name'] ?? '');

// Find the member by name if no id was given
if (!$id) {
    $stmt = $pdo->prepare('SELECT member_id, first_name, last_name FROM fn_get_members(:n)');
    $stmt->execute([':n' => $name]);
    $found = $stmt->fetchAll();

    if (count($found) === 0) {
        header('Location: kiosk.php?msg=notfound');
        exit;
    }
    if (count($found) > 1) {
        require __DIR__ . '/includes/head.php';
        ?>
<body class="bg-dark text-light">
  <main class="min-vh-100 d-flex align-items-center p-3">
    <div class="container" style="max-width:40rem">
      <h1 class="h3 fw-bold mb-4">Which one are you?</h1>
      <div class="list-group">
        <?php foreach ($found as $f): ?>
          <a class="list-group-item list-group-item-action fs-5" href="kiosk-welcome.php?id=<?= (int) $f['member_id'] ?>"><?= htmlspecialchars($f['first_name'] . ' ' . $f['last_name']) ?></a>
        <?php endforeach; ?>
      </div>
      <a class="btn btn-outline-light mt-4" href="kiosk.php">Back</a>
    </div>
  </main>
</body>
</html>
        <?php
        exit;
    }
    $id = (int) $found[0]['member_id'];
}

$stmt = $pdo->prepare(
    'SELECT m.member_id, m.first_name, m.last_name, ms.expiration_date,
            (ms.expiration_date - CURRENT_DATE) AS days_left
     FROM member m
     LEFT JOIN LATERAL (
         SELECT x.expiration_date FROM membership x
         WHERE x.member_id = m.member_id
         ORDER BY x.expiration_date DESC LIMIT 1
     ) ms ON true
     WHERE m.member_id = :id'
);
$stmt->execute([':id' => $id]);
$m = $stmt->fetch();

if (!$m) {
    header('Location: kiosk.php?msg=notfound');
    exit;
}

$active = $m['expiration_date'] !== null && $m['days_left'] >= 0;

require __DIR__ . '/includes/head.php';
?>

<body class="bg-dark text-light">
  <main class="min-vh-100 d-flex align-items-center p-3">
    <div class="container" style="max-width:56rem">
      <?php
      $messages = [
          'expired' => ['danger',  'Your membership has expired. Please see the front desk.'],
          'already' => ['warning', 'You are already logged in. Tap Log-out when you leave.'],
          'notin'   => ['warning', 'You have not logged in yet. Tap Log-in first.'],
          'error'   => ['danger',  'Something went wrong. Please ask the front desk.'],
      ];
      $note = $messages[$_GET['msg'] ?? ''] ?? null;
      if ($note): ?>
        <div class="alert alert-<?= $note[0] ?> fs-5 mb-4"><?= htmlspecialchars($note[1]) ?></div>
      <?php endif; ?>

      <div class="row g-4 align-items-center mb-5">
        <div class="col-12 col-md order-2 order-md-1">
          <p class="text-uppercase fw-semibold text-warning small mb-2" style="letter-spacing:.2em">Gym Membership System</p>
          <h1 class="display-6 fw-bold mb-4">Welcome, <?= htmlspecialchars($m['first_name']) ?>.</h1>
          <?php if ($active): ?>
            <p class="fs-5 mb-2">You still have <strong class="fs-3 text-warning"><?= (int) $m['days_left'] ?></strong> days left on your gym membership.</p>
            <p class="fs-5 mb-0">You&rsquo;ll expire on <strong class="fs-4 text-warning"><?= date('m-d-Y', strtotime($m['expiration_date'])) ?></strong></p>
          <?php else: ?>
            <p class="fs-5 mb-0 text-danger">Your membership has expired or hasn&rsquo;t started. Please see the front desk.</p>
          <?php endif; ?>
        </div>
        <div class="col-12 col-md-auto order-1 order-md-2 text-center">
          <img src="assets/img/avatar.svg" alt="Member photo" class="rounded-3 border border-secondary shadow" width="200" height="200">
        </div>
      </div>
      <form class="row g-3" action="actions/kiosk-action.php" method="post">
        <input type="hidden" name="member_id" value="<?= (int) $m['member_id'] ?>">
        <div class="col-12 col-sm-6">
          <button class="btn btn-warning fw-semibold w-100 py-5 display-6" type="submit" name="action" value="in"<?= $active ? '' : ' disabled' ?>>Log-in</button>
        </div>
        <div class="col-12 col-sm-6">
          <button class="btn btn-outline-light w-100 py-5 display-6" type="submit" name="action" value="out">Log-out</button>
        </div>
      </form>
      <div class="text-center mt-4"><a class="link-secondary" href="kiosk.php">Not you? Go back</a></div>
    </div>
  </main>
  <?php require __DIR__ . '/includes/scripts.php'; ?>
</body>

</html>