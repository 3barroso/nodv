import { Controller } from "@hotwired/stimulus";

let dismissed = false;

export default class extends Controller {
  connect() {
    this.element.hidden = dismissed;
  }

  dismiss() {
    dismissed = true;
    this.element.hidden = true;
  }
}