import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { kind: String }

  connect() {
    if (!["success", "error"].includes(this.kindValue) || !window.AudioContext) return

    const audio = new window.AudioContext()
    audio.resume().then(() => {
      if (this.kindValue === "success") {
        this.playTone(audio, 880, 0, 0.1)
        this.playTone(audio, 1175, 0.14, 0.14)
      } else {
        this.playTone(audio, 330, 0, 0.18)
        this.playTone(audio, 262, 0.25, 0.22)
      }

      window.setTimeout(() => audio.close(), 700)
    }).catch(error => {
      console.warn("Could not play beep.", error)
    })
  }

  playTone(audio, frequency, startOffset, duration) {
    const oscillator = audio.createOscillator()
    const gain = audio.createGain()
    const start = audio.currentTime + startOffset
    const end = start + duration

    oscillator.frequency.value = frequency
    gain.gain.setValueAtTime(0.0001, start)
    gain.gain.exponentialRampToValueAtTime(0.4, start + 0.015)
    gain.gain.setValueAtTime(0.15, end - 0.015)
    gain.gain.exponentialRampToValueAtTime(0.0001, end)
    oscillator.connect(gain)
    gain.connect(audio.destination)
    oscillator.start(start)
    oscillator.stop(end)
  }
}
