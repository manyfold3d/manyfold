import { Controller } from '@hotwired/stimulus'
import { Modal } from 'bootstrap'

// Connects to data-controller="software-updated-modal"
export default class extends Controller {
  static values = {
    version: String,
    savePath: String
  }

  declare versionValue: string
  declare savePathValue: string

  connect (): void {
    const modal = new Modal(this.element)
    modal.show()

    // Store latest version into settings
    const xhr = new XMLHttpRequest()
    xhr.open('PATCH', this.savePathValue, true)
    xhr.setRequestHeader('Content-Type', 'application/json')
    xhr.setRequestHeader('Accept', 'application/json')
    xhr.send(JSON.stringify({
      authenticity_token: (document.querySelector('meta[name="csrf-token"]')?.getAttribute('content') ?? ''),
      release_notes_seen: this.versionValue
    }))
  }
}
