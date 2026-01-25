// ABOUTME: Formats ISO timestamps into the browser's local time.
// ABOUTME: Updates text content for elements displaying absolute times.
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { datetime: String }

  connect() {
    if (!this.hasDatetimeValue) {
      return
    }

    const date = new Date(this.datetimeValue)
    if (Number.isNaN(date.getTime())) {
      return
    }

    const formatter = new Intl.DateTimeFormat(undefined, {
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
      hour: "2-digit",
      minute: "2-digit",
      second: "2-digit"
    })

    this.element.textContent = formatter.format(date)
  }
}
