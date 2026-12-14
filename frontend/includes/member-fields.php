<?php
// Shared member fields. Expects $p = id prefix ('am' add, 'em' edit), $base.
$isEdit = ($p === 'em');
?>
<div class="row g-3">
  <div class="col-md-6">
    <label class="form-label" for="<?= $p ?>First">First name</label>
    <input class="form-control" id="<?= $p ?>First" name="first_name" maxlength="50" autocomplete="off" required data-ph-name>
    <div class="invalid-feedback">Letters and spaces only.</div>
  </div>
  <div class="col-md-6">
    <label class="form-label" for="<?= $p ?>Last">Last name</label>
    <input class="form-control" id="<?= $p ?>Last" name="last_name" maxlength="50" autocomplete="off" required data-ph-name>
    <div class="invalid-feedback">Letters and spaces only.</div>
  </div>
</div>
<?php if ($contact ?? true): ?>
<div class="row g-3">
  <div class="col-md-6">
    <label class="form-label" for="<?= $p ?>Phone">Phone</label>
    <input class="form-control" id="<?= $p ?>Phone" name="phone" type="tel" inputmode="numeric"
           maxlength="11" placeholder="09171234567" autocomplete="off" data-ph-phone>
    <div class="invalid-feedback">Enter 11 digits starting with 09.</div>
  </div>
  <div class="col-md-6">
    <label class="form-label" for="<?= $p ?>Email">Email</label>
    <input class="form-control" id="<?= $p ?>Email" name="email" type="email" maxlength="150" autocomplete="off">
  </div>
  <div class="col-12 form-text mt-1">Phone or email is required.</div>
</div>
<?php endif; ?>

<?php if ($isEdit): ?>
<div>
  <label class="form-label">Address</label>
  <p class="mb-2" id="emCurrentAddress">—</p>
  <div class="form-check">
    <input class="form-check-input" type="checkbox" id="emChangeAddr" name="change_address" value="1">
    <label class="form-check-label" for="emChangeAddr">Change address</label>
  </div>
</div>
<?php endif; ?>

<div class="vstack gap-3 <?= $isEdit ? 'd-none' : '' ?>" id="<?= $p ?>AddrFields" data-ph-address>
  <?php if (!$isEdit): ?><label class="form-label mb-0">Address (Philippines)</label><?php endif; ?>
  <select class="form-select" name="region" aria-label="Region" <?= $isEdit ? '' : 'required' ?>>
    <option value="">Loading regions…</option>
  </select>
  <select class="form-select" name="province" aria-label="Province" disabled>
    <option value="">Select province</option>
  </select>
  <select class="form-select" name="city" aria-label="City or municipality" disabled <?= $isEdit ? '' : 'required' ?>>
    <option value="">Select city / municipality</option>
  </select>
  <select class="form-select" name="barangay" aria-label="Barangay" disabled <?= $isEdit ? '' : 'required' ?>>
    <option value="">Select barangay</option>
  </select>
  <input class="form-control" name="street" maxlength="200" placeholder="House no., street, subdivision" aria-label="Street" autocomplete="off" <?= $isEdit ? '' : 'required' ?>>
</div>

<div>
  <label class="form-label" for="<?= $p ?>Photo">Photo</label>
  <div class="d-flex align-items-center gap-3">
    <img id="<?= $p ?>PhotoPreview" src="<?= $base ?>assets/img/avatar.svg" alt="Photo preview" width="64" height="64" class="rounded border object-fit-cover">
    <input class="form-control" id="<?= $p ?>Photo" name="photo" type="file" accept="image/jpeg,image/png,image/webp" data-preview="#<?= $p ?>PhotoPreview">
  </div>
</div>