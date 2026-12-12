</div>
  </main>

  </div><!-- /.row -->
</div>

<div class="modal fade" id="addMemberModal" tabindex="-1" aria-labelledby="addMemberLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-scrollable">
    <form class="modal-content" action="<?= $base ?>actions/member-add.php" method="post" enctype="multipart/form-data" data-contact-group>
      <div class="modal-header">
        <h2 class="modal-title fs-5" id="addMemberLabel">Add a member</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
      </div>
      <div class="modal-body vstack gap-3">
        <?php $p = 'am'; $contact = true; require __DIR__ . '/member-fields.php'; ?>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-primary">Save member</button>
      </div>
    </form>
  </div>
</div>

<div class="modal fade" id="editMemberModal" tabindex="-1" aria-labelledby="editMemberLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-scrollable">
    <form class="modal-content" action="<?= $base ?>actions/member-edit.php" method="post" enctype="multipart/form-data" data-contact-group>
      <input type="hidden" name="member_id" id="emId">
      <div class="modal-header">
        <h2 class="modal-title fs-5" id="editMemberLabel">Edit member</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
      </div>
      <div class="modal-body vstack gap-3">
        <?php $p = 'em'; $contact = true; require __DIR__ . '/member-fields.php'; ?>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-primary">Save changes</button>
      </div>
    </form>
  </div>
</div>

<?php require __DIR__ . '/scripts.php'; ?>
<script>
  document.addEventListener('DOMContentLoaded', () => {
    const modal = document.getElementById('editMemberModal');
    if (!modal) return;
    modal.addEventListener('show.bs.modal', (e) => {
      const b = e.relatedTarget;
      if (!b) return;
      const set = (id, val) => {
        const el = document.getElementById(id);
        if (el) el.value = val || '';
      };
      set('emId', b.dataset.id);
      set('emName', b.dataset.name);
      set('emPhone', b.dataset.phone);
      set('emEmail', b.dataset.email);
      set('emAddress', b.dataset.address);
    });
  });
</script>