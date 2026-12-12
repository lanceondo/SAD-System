<?php
$role = 'staff';
$active = 'trash';
$title = 'Trash Bin';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
$pdo = getDbConnection();

$pdo->exec('CALL sp_purge_expired_trash()');

$trashed = $pdo->query('SELECT * FROM fn_get_trashed_members()')->fetchAll();

$note = ($_GET['msg'] ?? '') === 'restored'
    ? ['success', 'Member restored to the active list.']
    : null;

require __DIR__ . '/../includes/header.php';
?>
<?php if ($note): ?>
  <div class="alert alert-<?= $note[0] ?>"><?= htmlspecialchars($note[1]) ?></div>
<?php endif; ?>

<p class="text-body-secondary mb-3">
  Deleted members remain here for <strong>30 days</strong> before eligible records without transaction or attendance history are automatically purged.
</p>

<form class="input-group mb-4" role="search" data-filter-table="#trashTable">
  <input type="search" class="form-control" placeholder="Search trashed members" aria-label="Search trashed members">
  <button class="btn btn-outline-secondary" type="submit">Search</button>
</form>

<div class="card shadow-sm p-0"><div class="card-body p-0"><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="trashTable">
    <thead class="table-light">
      <tr>
        <th scope="col">Code</th>
        <th scope="col">Name</th>
        <th scope="col">Contact</th>
        <th scope="col">Deleted on</th>
        <th scope="col">Time left</th>
        <th scope="col" class="text-end"></th>
      </tr>
    </thead>
    <tbody>
      <?php foreach ($trashed as $t): ?>
        <?php
          $days = (int) $t['days_left'];
          $badgeClass = $days <= 5 ? 'text-bg-danger' : 'text-bg-warning';
          $contact = $t['contact_number'] !== '-' ? $t['contact_number'] : ($t['email'] !== '-' ? $t['email'] : '—');
        ?>
        <tr>
          <td class="text-nowrap"><?= htmlspecialchars($t['member_code']) ?></td>
          <td><?= htmlspecialchars($t['full_name']) ?></td>
          <td><?= htmlspecialchars($contact) ?></td>
          <td><?= date('m-d-Y g:i A', strtotime($t['deleted_at'])) ?></td>
          <td><span class="badge <?= $badgeClass ?>"><?= $days ?> <?= $days === 1 ? 'day' : 'days' ?> left</span></td>
          <td class="text-end text-nowrap">
            <button type="button" class="btn btn-outline-success btn-sm"
              data-bs-toggle="modal" data-bs-target="#restoreMemberModal"
              data-id="<?= (int) $t['member_id'] ?>"
              data-name="<?= htmlspecialchars($t['full_name']) ?>">Restore</button>
          </td>
        </tr>
      <?php endforeach; ?>
      <?php if (!$trashed): ?>
        <tr><td colspan="6" class="text-center text-body-secondary py-4">Trash Bin is empty.</td></tr>
      <?php endif; ?>
    </tbody>
  </table>
</div></div></div>

<div class="modal fade" id="restoreMemberModal" tabindex="-1" aria-labelledby="restoreMemberLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-centered">
    <form class="modal-content" action="../actions/member-restore.php" method="post">
      <input type="hidden" name="member_id" id="rmId">
      <div class="modal-header">
        <h2 class="modal-title fs-5" id="restoreMemberLabel">Restore member</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
      </div>
      <div class="modal-body">
        <p class="mb-0">Restore <strong id="rmName"></strong> back to the active members list?</p>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-success">Yes, restore</button>
      </div>
    </form>
  </div>
</div>

<script>
  document.getElementById('restoreMemberModal').addEventListener('show.bs.modal', (e) => {
    const b = e.relatedTarget;
    if (!b) return;
    document.getElementById('rmId').value = b.dataset.id || '';
    document.getElementById('rmName').textContent = b.dataset.name || '';
  });
  if (location.search.includes('msg=')) history.replaceState(null, '', 'trash.php');
</script>

<?php require __DIR__ . '/../includes/footer.php'; ?>