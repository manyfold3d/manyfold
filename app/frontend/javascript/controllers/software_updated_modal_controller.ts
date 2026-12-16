import { Controller } from '@hotwired/stimulus'
import { Modal } from 'bootstrap'

// Connects to data-controller="software-updated-modal"
export default class extends Controller {
  static values = {
    version: String
  }

  declare versionValue: string

  connect (): void {
    const modal = new Modal(this.element)
    this.element.addEventListener('hide.bs.modal', this.onHide.bind(this))
    modal.show()
  }

  onHide (): void {
    console.log('seen ' + this.versionValue)
  }
}
