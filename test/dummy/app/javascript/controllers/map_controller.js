// A stand-in for a host application's Stimulus controller. The integration tests
// point stack frames at this file, so the line numbers below have to stay stable:
// SolidErrors::BacktraceLine reads the surrounding source straight off disk.

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["canvas"]

  connect() {
    this.map = null
    this.render()
  }

  render() {
    // Line 17 — referenced by test/integration/solid_errors_test.rb.
    this.map.setCenter(this.center)
  }

  disconnect() {
    this.map?.remove()
  }
}
