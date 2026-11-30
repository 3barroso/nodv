import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["button"];

  toggleAll() {
    const phaseButtons = this.element.querySelectorAll('button[data-phase-disclosure-target="button"]');
    const expandAll = !Array.from(phaseButtons).some((button) => button.getAttribute("aria-expanded") === "true");

    phaseButtons.forEach((button) => {
      const expanded = button.getAttribute("aria-expanded") === "true";
      if (expanded !== expandAll) button.click();
    });

    const label = expandAll ? "Collapse all" : "Expand all";
    this.buttonTarget.textContent = label;
    this.buttonTarget.setAttribute("aria-label", label);
  }
}