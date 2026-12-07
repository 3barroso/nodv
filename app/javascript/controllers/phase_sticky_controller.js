import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  connect() {
    this.resizeObserver = new ResizeObserver(() => this.updateOffsets());
    this.rootHeaders.forEach((header) => this.resizeObserver.observe(header));
    this.updateOffsets();
  }

  disconnect() {
    this.resizeObserver?.disconnect();
  }

  get rootHeaders() {
    return this.element.querySelectorAll('[data-phase-sticky-target="rootHeader"]');
  }

  updateOffsets() {
    this.element.querySelectorAll('[data-phase-sticky-root="true"]').forEach((rootSection) => {
      const rootHeader = rootSection.querySelector(':scope > [data-phase-sticky-target="rootHeader"]');
      if (!rootHeader) return;

      const topOffset = rootHeader.getBoundingClientRect().height;
      rootSection.querySelectorAll('[data-phase-sticky-target="subphaseHeader"]').forEach((subphaseHeader) => {
        subphaseHeader.style.top = `${topOffset}px`;
      });
    });
  }
}
