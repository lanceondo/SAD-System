<?php
// Shared member detail fields. Expects $p = id prefix ('am' for add, 'em' for edit), $base.
// $contact = false hides phone/email (the add form only asks name, address, photo).
?>
<div>
  <label class="form-label" for="<?= $p ?>Name">Full name</label>
  <input class="form-control" id="<?= $p ?>Name" name="name" autocomplete="off" required>
</div>
<?php if ($contact ?? true): ?>
<div class="row g-3">
  <div class="col-md-6">
    <label class="form-label" for="<?= $p ?>Phone">Phone</label>
    <input class="form-control" id="<?= $p ?>Phone" name="phone" type="tel" autocomplete="off">
  </div>
  <div class="col-md-6">
    <label class="form-label" for="<?= $p ?>Email">Email</label>
    <input class="form-control" id="<?= $p ?>Email" name="email" type="email" autocomplete="off">
  </div>
  <div class="col-12 form-text mt-1">Phone or email is required.</div>
</div>
<?php endif; ?>
<div>
  <label class="form-label" for="<?= $p ?>Address">Address</label>
  <textarea class="form-control" id="<?= $p ?>Address" name="address" rows="2" required></textarea>
</div>
<div>
  <label class="form-label" for="<?= $p ?>Photo">Photo</label>
  <div class="d-flex align-items-center gap-3">
    <img id="<?= $p ?>PhotoPreview" src="<?= $base ?>assets/img/avatar.svg" alt="Photo preview" width="64" height="64" class="rounded border object-fit-cover">
    <input class="form-control" id="<?= $p ?>Photo" name="photo" type="file" accept="image/*" data-preview="#<?= $p ?>PhotoPreview">
  </div>
</div>
