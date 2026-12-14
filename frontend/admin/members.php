<?php
$showArchived = isset($_GET['archived']);

$role = 'admin';
$active = 'members';
$title = $showArchived ? 'Archived members' : 'Members';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
require_once __DIR__ . '/../includes/auth.php';
require_role($role, $base);   // check the login first, then connect as that role
$pdo = getDbConnection();

// --- Search + paging (done in the database) ---
$q       = mb_substr(trim((string) ($_GET['q'] ?? '')), 0, 100);
$search  = $q === '' ? null : $q;
$perPage = 25;

$cnt = $pdo->prepare('SELECT fn_count_members(:s, ' . ($showArchived ? 'TRUE' : 'FALSE') . ')');
$cnt->bindValue(':s', $search);
$cnt->execute();
$total = (int) $cnt->fetchColumn();

$pages  = max(1, (int) ceil($total / $perPage));
$page   = min($pages, max(1, (int) ($_GET['page'] ?? 1)));
$offset = ($page - 1) * $perPage;

$fn = $showArchived ? 'fn_search_archived_members' : 'fn_search_members';
$stmt = $pdo->prepare("SELECT * FROM $fn(:s, :l, :o)");
$stmt->bindValue(':s', $search);
$stmt->bindValue(':l', $perPage, PDO::PARAM_INT);
$stmt->bindValue(':o', $offset, PDO::PARAM_INT);
$stmt->execute();
$rows = $stmt->fetchAll();

function members_url(array $p): string
{
    $p = array_filter($p, fn($v) => $v !== null && $v !== '');
    if (($p['page'] ?? 1) == 1) unset($p['page']);
    return 'members.php' . ($p ? '?' . http_build_query($p) : '');
}
$qs = ['q' => $q, 'archived' => $showArchived ? 1 : null];

$messages = [
    'archived' => ['success', 'Member archived. You can restore them from the Archived list.'],
    'restored' => ['success', 'Member restored.'],
];
$note = $messages[$_GET['msg'] ?? ''] ?? null;

require __DIR__ . '/../includes/header.php';
?>
<?php if ($note): ?>
  <div class="alert alert-<?= $note[0] ?>"><?= htmlspecialchars($note[1]) ?></div>
<?php endif; ?>

<div class="d-flex flex-column flex-sm-row gap-2 mb-4">
  <form class="input-group" role="search" action="members.php" method="get">
    <?php if ($showArchived): ?><input type="hidden" name="archived" value="1"><?php endif; ?>
    <input type="search" class="form-control" name="q" value="<?= htmlspecialchars($q) ?>" maxlength="100"
           placeholder="Search by name or member ID" aria-label="Search members">
    <button class="btn btn-outline-secondary" type="submit">Search</button>
    <?php if ($q !== ''): ?>
      <a class="btn btn-outline-secondary" href="<?= members_url(['archived' => $qs['archived']]) ?>">Clear</a>
    <?php endif; ?>
  </form>
  <?php if ($showArchived): ?>
    <a class="btn btn-outline-secondary text-nowrap" href="members.php">&larr; Active members</a>
  <?php else: ?>
    <a class="btn btn-outline-secondary text-nowrap" href="members.php?archived=1">Archived</a>
  <?php endif; ?>
</div>

<?php if ($showArchived): ?>
<div class="card shadow-sm p-0"><div class="card-body p-0"><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="membersTable">
    <thead class="table-light">
      <tr><th scope="col">Name</th><th scope="col">Member ID</th><th scope="col">Archived on</th><th scope="col" class="text-end"></th></tr>
    </thead>
    <tbody>
      <?php foreach ($rows as $a): ?>
        <tr>
          <td><?= htmlspecialchars($a['full_name']) ?></td>
          <td><?= htmlspecialchars($a['member_code']) ?></td>
          <td><?= date('m-d-Y', strtotime($a['archived_at'])) ?></td>
          <td class="text-end">
            <form action="../actions/member-archive.php" method="post" class="d-inline">
              <input type="hidden" name="member_id" value="<?= (int) $a['member_id'] ?>">
              <input type="hidden" name="action" value="restore">
              <button class="btn btn-outline-secondary btn-sm" type="submit">Restore</button>
            </form>
          </td>
        </tr>
      <?php endforeach; ?>
      <?php if (!$rows): ?>
        <tr><td colspan="4" class="text-center text-body-secondary py-4"><?= $q !== '' ? 'No archived members match your search.' : 'No archived members.' ?></td></tr>
      <?php endif; ?>
    </tbody>
  </table>
</div></div></div>

<?php else: ?>
<div class="card shadow-sm p-0"><div class="card-body p-0"><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="membersTable">
    <thead class="table-light">
      <tr><th scope="col">Name</th><th scope="col">Membership</th><th scope="col">Expiration</th><th scope="col" class="text-end"></th></tr>
    </thead>
    <tbody>
      <?php foreach ($rows as $m): ?>
        <?php
          $exp   = $m['expiration_date'] ? date('m-d-Y', strtotime($m['expiration_date'])) : '—';
          $phone = $m['contact_number'] === '-' ? '' : $m['contact_number'];
          $email = $m['email'] === '-' ? '' : $m['email'];
        ?>
        <tr>
          <td><?= htmlspecialchars($m['full_name']) ?></td>
          <td><?= htmlspecialchars($m['plan_name'] ?? 'None') ?></td>
          <td><?= $exp ?></td>
          <td class="text-end text-nowrap">
            <button type="button" class="btn btn-outline-secondary btn-sm me-1" data-bs-toggle="modal" data-bs-target="#editMemberModal"
              data-id="<?= (int) $m['member_id'] ?>"
              data-first="<?= htmlspecialchars($m['first_name']) ?>"
              data-last="<?= htmlspecialchars($m['last_name']) ?>"
              data-phone="<?= htmlspecialchars($phone) ?>"
              data-email="<?= htmlspecialchars($email) ?>"
              data-address="<?= htmlspecialchars($m['address'] ?? '') ?>"
              data-photo="<?= htmlspecialchars($m['photo_path'] ?? '') ?>">Edit</button>
            <a class="btn btn-primary btn-sm me-1" href="member-profile.php?id=<?= (int) $m['member_id'] ?>">Profile</a>
            <button type="button" class="btn btn-outline-danger btn-sm" data-bs-toggle="modal" data-bs-target="#archiveModal"
              data-id="<?= (int) $m['member_id'] ?>"
              data-name="<?= htmlspecialchars($m['full_name']) ?>">Archive</button>
          </td>
        </tr>
      <?php endforeach; ?>
      <?php if (!$rows): ?>
        <tr><td colspan="4" class="text-center text-body-secondary py-4"><?= $q !== '' ? 'No members match your search.' : 'No members yet.' ?></td></tr>
      <?php endif; ?>
    </tbody>
  </table>
</div></div></div>

<div class="modal fade" id="archiveModal" tabindex="-1" aria-labelledby="archiveLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-centered">
    <form class="modal-content" action="../actions/member-archive.php" method="post">
      <input type="hidden" name="member_id" id="archiveId">
      <input type="hidden" name="action" value="archive">
      <div class="modal-header">
        <h2 class="modal-title fs-5" id="archiveLabel">Archive member</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
      </div>
      <div class="modal-body">
        <p class="mb-2">Archive <strong id="archiveName"></strong>?</p>
        <p class="small text-body-secondary mb-0">They will be hidden from the Members list and can't check in at the kiosk. Their payments and visits stay on record, and you can restore them anytime from the Archived list.</p>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-danger">Yes, archive</button>
      </div>
    </form>
  </div>
</div>
<script>
  document.getElementById('archiveModal').addEventListener('show.bs.modal', (e) => {
    document.getElementById('archiveId').value = e.relatedTarget.dataset.id;
    document.getElementById('archiveName').textContent = e.relatedTarget.dataset.name;
  });
</script>
<?php endif; ?>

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
        <a class="page-link" href="<?= members_url($qs + ['page' => $page - 1]) ?>">&laquo; Prev</a>
      </li>
      <?php if ($page > 3): ?>
        <li class="page-item"><a class="page-link" href="<?= members_url($qs + ['page' => 1]) ?>">1</a></li>
        <li class="page-item disabled"><span class="page-link">…</span></li>
      <?php endif; ?>
      <?php for ($i = max(1, $page - 2); $i <= min($pages, $page + 2); $i++): ?>
        <li class="page-item <?= $i === $page ? 'active' : '' ?>">
          <a class="page-link" href="<?= members_url($qs + ['page' => $i]) ?>"><?= $i ?></a>
        </li>
      <?php endfor; ?>
      <?php if ($page < $pages - 2): ?>
        <li class="page-item disabled"><span class="page-link">…</span></li>
        <li class="page-item"><a class="page-link" href="<?= members_url($qs + ['page' => $pages]) ?>"><?= number_format($pages) ?></a></li>
      <?php endif; ?>
      <li class="page-item <?= $page >= $pages ? 'disabled' : '' ?>">
        <a class="page-link" href="<?= members_url($qs + ['page' => $page + 1]) ?>">Next &raquo;</a>
      </li>
    </ul>
  </nav>
  <?php endif; ?>
</div>
<?php endif; ?>

<script>
  // Remove ?msg=... from the address bar after showing it, keep search and page
  const u = new URL(location.href);
  if (u.searchParams.has('msg')) {
    u.searchParams.delete('msg');
    history.replaceState(null, '', u.pathname.split('/').pop() + u.search);
  }
</script>

<?php require __DIR__ . '/../includes/footer.php'; ?>