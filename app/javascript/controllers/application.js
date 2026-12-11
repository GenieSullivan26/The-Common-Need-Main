import { Application } from "@hotwired/stimulus"

const application = window.Stimulus || Application.start()
application.debug = false
window.Stimulus = application

export { application }
