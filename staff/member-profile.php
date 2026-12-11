<?php
$role = 'staff';
$active = 'members';
$title = 'Member profile';
$base = '../';
require __DIR__ . '/../includes/header.php';
?>
<a class="btn btn-link px-0 mb-3" href="members.php">&larr; Back to members</a><div class="card shadow-sm mb-4"><div class="card-body">
  <div class="row g-4 align-items-center">
    <div class="col-12 col-md order-2 order-md-1">
      <dl class="row mb-0">
        <dt class="col-sm-3">Name</dt><dd class="col-sm-9">Maria Santos</dd>
        <dt class="col-sm-3">Details</dt><dd class="col-sm-9">Member since 01-15-2026</dd>
        <dt class="col-sm-3">Status</dt><dd class="col-sm-9"><span class="badge text-bg-success">Active</span></dd>
        <dt class="col-sm-3">Expire</dt><dd class="col-sm-9">12-13-2026</dd>
      </dl>
      <button type="button" class="btn btn-outline-secondary btn-sm mt-3" data-bs-toggle="modal" data-bs-target="#editMemberModal" data-name="Maria Santos" data-plan="Monthly" data-exp="2026-12-13">Edit member</button>
    </div>
    <div class="col-12 col-md-auto order-1 order-md-2 text-center"><img src="../assets/img/avatar.svg" alt="Member photo" class="rounded-3 border" width="160" height="160"></div>
  </div>
</div></div><div class="card shadow-sm "><div class="card-body"><h2 class="h5 mb-3">Record payment</h2>
<form class="row g-3" action="#">
  <div class="col-12"><label class="form-label" for="payName">Name</label>
    <input class="form-control" id="payName" value="Maria Santos" readonly></div>
  <div class="col-md-6"><label class="form-label" for="payType">Type</label>
    <select class="form-select" id="payType" required><option>Monthly</option><option>Quarterly</option><option>Annually</option></select></div>
  <div class="col-md-6"><label class="form-label" for="payMethod">Method</label>
    <select class="form-select" id="payMethod" required><option>Cash</option><option>Online</option></select></div>
  <div class="col-12 text-end"><button class="btn btn-primary px-4" type="submit">Submit</button></div>
</form></div></div>

<?php require __DIR__ . '/../includes/footer.php'; ?>
