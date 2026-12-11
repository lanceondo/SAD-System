// Client-side filtering for any <form data-filter-table="#tableId">
document.querySelectorAll("form[data-filter-table]").forEach((form) => {
  const table = document.querySelector(form.dataset.filterTable);
  const input = form.querySelector("input");
  if (!table || !input) return;
  const filter = () => {
    const q = input.value.trim().toLowerCase();
    table.querySelectorAll("tbody tr").forEach((tr) => {
      tr.hidden = q !== "" && !tr.textContent.toLowerCase().includes(q);
    });
  };
  form.addEventListener("submit", (e) => { e.preventDefault(); filter(); });
  input.addEventListener("input", filter);
});

// Prefill the edit-member modal from the clicked button's data-* attributes
const editModal = document.getElementById("editMemberModal");
if (editModal) {
  editModal.addEventListener("show.bs.modal", (e) => {
    const b = e.relatedTarget;
    if (!b) return;
    editModal.querySelector("#emId").value = b.dataset.id || "";
    editModal.querySelector("#emName").value = b.dataset.name || "";
    editModal.querySelector("#emPlan").value = b.dataset.plan || "Monthly";
    editModal.querySelector("#emExp").value = b.dataset.exp || "";
  });
}
