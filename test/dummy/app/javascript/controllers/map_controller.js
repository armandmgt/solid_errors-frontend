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
    // Centre on the activity's first recorded point once the map is ready.
    this.map.setCenter(this.center)
  }

  disconnect() {
    this.map?.remove()
  }
}
