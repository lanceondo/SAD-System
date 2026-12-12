<?php
$role = 'admin';
$active = 'members';
$title = 'Members';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
$pdo = getDbConnection();
$stmt = $pdo->prepare('SELECT * FROM fn_get_member_list(CAST(:search AS VARCHAR))');
$stmt->execute([':search' => null]);
$members = $stmt->fetchAll();

$details = [];
foreach ($pdo->query('SELECT * FROM fn_get_members(NULL)')->fetchAll() as $d) {
  $details[$d['member_id']] = $d;
}

require __DIR__ . '/../includes/header.php';
?>
<?php if (($_GET['msg'] ?? '') === 'trashed'): ?>
  <div class="alert alert-warning">
    Member moved to the <a href="trash.php" class="alert-link">Trash Bin</a>. You can restore them within 30 days.
  </div>
<?php endif; ?>

<form class="input-group mb-4" role="search" data-filter-table="#membersTable">
  <input type="search" class="form-control" placeholder="Search for a member" aria-label="Search members">
  <button class="btn btn-outline-secondary" type="submit">Search</button>
</form>

<div class="card shadow-sm p-0">
  <div class="card-body p-0">
    <div class="table-responsive">
      <table class="table table-striped table-hover align-middle mb-0" id="membersTable">
        <thead class="table-light">
          <tr>
            <th scope="col">Name</th>
            <th scope="col">Membership</th>
            <th scope="col">Expiration</th>
            <th scope="col" class="text-end"></th>
          </tr>
        </thead>
        <tbody>
          <?php foreach ($members as $m): ?>
            <?php
            $exp = $m['expiration_date'] ? date('m-d-Y', strtotime($m['expiration_date'])) : '—';
            $d = $details[$m['member_id']] ?? [];
            $phone = ($d['contact_number'] ?? '') === '-' ? '' : ($d['contact_number'] ?? '');
            $email = ($d['email'] ?? '') === '-' ? '' : ($d['email'] ?? '');
            ?>
            <tr>
              <td><?= htmlspecialchars($m['full_name']) ?></td>
              <td><?= htmlspecialchars($m['plan_name'] ?? 'None') ?></td>
              <td><?= $exp ?></td>
              <td class="text-end text-nowrap">
                <button type="button" class="btn btn-outline-secondary btn-sm me-1" data-bs-toggle="modal" data-bs-target="#editMemberModal"
                  data-id="<?= (int) $m['member_id'] ?>"
                  data-name="<?= htmlspecialchars($m['full_name']) ?>"
                  data-phone="<?= htmlspecialchars($phone) ?>"
                  data-email="<?= htmlspecialchars($email) ?>"
                  data-address="<?= htmlspecialchars($d['address'] ?? '') ?>">Edit</button>
                <button type="button" class="btn btn-outline-danger btn-sm me-1" data-bs-toggle="modal" data-bs-target="#deleteMemberModal"
                  data-id="<?= (int) $m['member_id'] ?>"
                  data-name="<?= htmlspecialchars($m['full_name']) ?>">Delete</button>
                <a class="btn btn-primary btn-sm" href="member-profile.php?id=<?= (int) $m['member_id'] ?>">Profile</a>
              </td>
            </tr>
          <?php endforeach; ?>
          <?php if (!$members): ?>
            <tr>
              <td colspan="4" class="text-center text-body-secondary py-4">No members yet.</td>
            </tr>
          <?php endif; ?>
        </tbody>
      </table>
    </div>
  </div>
</div>
<script>
  if (location.search.includes('msg=')) history.replaceState(null, '', 'members.php');
</script>
<?php require __DIR__ . '/../includes/footer.php'; ?>