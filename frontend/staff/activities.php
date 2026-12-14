<?php
$role = 'staff';
$active = 'activities';
$title = 'Activities';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
require_once __DIR__ . '/../includes/auth.php';
require_role($role, $base);   // check the login first, then connect as that role
$pdo = getDbConnection();

// Close visits from earlier days that were never logged out
$pdo->query('SELECT fn_close_stale_attendance()');

// --- Search + paging (done in the database) ---
$q       = mb_substr(trim((string) ($_GET['q'] ?? '')), 0, 100);
$perPage = 25;

// The search itself lives in the database (fn_search_attendance / fn_count_attendance)
$term = $q !== '' ? $q : null;

$cnt = $pdo->prepare('SELECT fn_count_attendance(:q)');
$cnt->execute([':q' => $term]);
$total = (int) $cnt->fetchColumn();

$pages  = max(1, (int) ceil($total / $perPage));
$page   = min($pages, max(1, (int) ($_GET['page'] ?? 1)));
$offset = ($page - 1) * $perPage;

$stmt = $pdo->prepare('SELECT * FROM fn_search_attendance(:q, :l, :o)');
$stmt->bindValue(':q', $term);
$stmt->bindValue(':l', $perPage, PDO::PARAM_INT);
$stmt->bindValue(':o', $offset, PDO::PARAM_INT);
$stmt->execute();
$rows = $stmt->fetchAll();

function activities_url(array $p): string
{
    $p = array_filter($p, fn($v) => $v !== null && $v !== '');
    if (($p['page'] ?? 1) == 1) unset($p['page']);
    return 'activities.php' . ($p ? '?' . http_build_query($p) : '');
}

require __DIR__ . '/../includes/header.php';
?>
<form class="input-group mb-4" role="search" action="activities.php" method="get">
  <input type="search" class="form-control" name="q" value="<?= htmlspecialchars($q) ?>" maxlength="100"
         placeholder="Search by member, ID, date (12-13-2026) or time (3:05 PM)" aria-label="Search activities">
  <button class="btn btn-outline-secondary" type="submit">Search</button>
  <?php if ($q !== ''): ?>
    <a class="btn btn-outline-secondary" href="activities.php">Clear</a>
  <?php endif; ?>
</form>

<div class="card shadow-sm"><div class="card-body p-0"><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="activitiesTable">
    <thead class="table-light">
      <tr><th scope="col">Name</th><th scope="col">Login</th><th scope="col">Logout</th><th scope="col">Date</th></tr>
    </thead>
    <tbody>
      <?php foreach ($rows as $r): ?>
        <tr>
          <td><?= htmlspecialchars($r['full_name']) ?></td>
          <td><?= date('g:i A', strtotime($r['check_in'])) ?></td>
          <td>
            <?php if ($r['check_out']): ?>
              <?= date('g:i A', strtotime($r['check_out'])) ?>
              <?php if ($r['auto_logout']): ?><span class="badge text-bg-secondary">auto</span><?php endif; ?>
            <?php else: ?>
              &mdash;
            <?php endif; ?>
          </td>
          <td><?= date('m-d-Y', strtotime($r['check_in'])) ?></td>
        </tr>
      <?php endforeach; ?>
      <?php if (!$rows): ?>
        <tr><td colspan="4" class="text-center text-body-secondary py-4"><?= $q !== '' ? 'No activity matches your search.' : 'No check-ins yet.' ?></td></tr>
      <?php endif; ?>
    </tbody>
  </table>
</div></div></div>

<?php if ($total > 0): ?>
<div class="d-flex flex-column flex-sm-row justify-content-between align-items-center gap-2 mt-3">
  <p class="small text-body-secondary mb-0">
    Showing <?= number_format($offset + 1) ?>–<?= number_format($offset + count($rows)) ?>
    of <?= number_format($total) ?><?= $q !== '' ? ' matches' : '' ?>
  </p>
  <?php if ($pages > 1): ?>
  <nav aria-label="Pages">
    <ul class="pagination pagination-sm mb-0">
      <li class="page-item <?= $page <= 1 ? 'disabled' : '' ?>">
        <a class="page-link" href="<?= activities_url(['q' => $q, 'page' => $page - 1]) ?>">&laquo; Prev</a>
      </li>
      <?php if ($page > 3): ?>
        <li class="page-item"><a class="page-link" href="<?= activities_url(['q' => $q, 'page' => 1]) ?>">1</a></li>
        <li class="page-item disabled"><span class="page-link">…</span></li>
      <?php endif; ?>
      <?php for ($i = max(1, $page - 2); $i <= min($pages, $page + 2); $i++): ?>
        <li class="page-item <?= $i === $page ? 'active' : '' ?>">
          <a class="page-link" href="<?= activities_url(['q' => $q, 'page' => $i]) ?>"><?= $i ?></a>
        </li>
      <?php endfor; ?>
      <?php if ($page < $pages - 2): ?>
        <li class="page-item disabled"><span class="page-link">…</span></li>
        <li class="page-item"><a class="page-link" href="<?= activities_url(['q' => $q, 'page' => $pages]) ?>"><?= number_format($pages) ?></a></li>
      <?php endif; ?>
      <li class="page-item <?= $page >= $pages ? 'disabled' : '' ?>">
        <a class="page-link" href="<?= activities_url(['q' => $q, 'page' => $page + 1]) ?>">Next &raquo;</a>
      </li>
    </ul>
  </nav>
  <?php endif; ?>
</div>
<?php endif; ?>

<?php require __DIR__ . '/../includes/footer.php'; ?>