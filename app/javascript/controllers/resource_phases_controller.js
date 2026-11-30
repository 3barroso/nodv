import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["phaseSelect", "subphaseSelect", "addButton", "selectedList", "emptyMessage"];

  connect() {
    this.updateSubphases();
  }

  updateSubphases() {
    const phaseId = this.phaseSelectTarget.value;

    Array.from(this.subphaseSelectTarget.options).forEach((option) => {
      if (option.dataset.parentId) {
        option.hidden = option.dataset.parentId !== phaseId;
      }
    });

    this.subphaseSelectTarget.value = "";
    this.subphaseSelectTarget.disabled = !phaseId;
    this.addButtonTarget.disabled = !phaseId;
  }

  addPhase() {
    const isSubphase = Boolean(this.subphaseSelectTarget.value);
    const selectedOption = isSubphase
      ? this.subphaseSelectTarget.selectedOptions[0]
      : this.phaseSelectTarget.selectedOptions[0];
    const phaseId = selectedOption?.value;

    if (!phaseId || this.selectedListTarget.querySelector(`[data-phase-id="${phaseId}"]`)) return;

    const label = isSubphase
      ? `${this.phaseSelectTarget.selectedOptions[0].textContent} / ${selectedOption.textContent}`
      : selectedOption.textContent;
    const item = document.createElement("li");
    item.dataset.phaseId = phaseId;
    item.className = "flex items-center justify-between gap-3 rounded-md border border-slate-200 px-3 py-2";

    const input = document.createElement("input");
    input.type = "hidden";
    input.name = "resource[phase_ids][]";
    input.value = phaseId;

    const name = document.createElement("span");
    name.className = "text-sm text-slate-700";
    name.textContent = label;

    const removeButton = document.createElement("button");
    removeButton.type = "button";
    removeButton.dataset.action = "click->resource-phases#removePhase";
    removeButton.setAttribute("aria-label", `Remove ${label}`);
    removeButton.className = "shrink-0 text-sm font-medium text-blue-700 hover:underline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-700";
    removeButton.textContent = "Remove";

    item.append(input, name, removeButton);
    this.selectedListTarget.append(item);
    this.emptyMessageTarget.classList.add("hidden");
    this.subphaseSelectTarget.value = "";
  }

  removePhase(event) {
    event.currentTarget.closest("[data-phase-id]").remove();
    this.emptyMessageTarget.classList.toggle("hidden", this.selectedListTarget.children.length > 0);
  }
}