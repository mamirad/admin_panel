import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    connect() {
        alert("Select2 controller connected");
        if ($(this.element).hasClass("select2-hidden-accessible")) return

        $(this.element).select2({
            width: "100%",
            allowClear: false
        })
    }

    disconnect() {
        if ($(this.element).hasClass("select2-hidden-accessible")) {
            $(this.element).select2("destroy")
        }
    }
}