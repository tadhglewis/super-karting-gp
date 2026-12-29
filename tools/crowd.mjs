// node tools/crowd.mjs <tape> <ws address> <code> <folder of devslistened>: 19 people come into a room and drive as on the tape, over a real connection.
// The tape: TAPE=/tmp/tape.json godot --headless --path godot -s test/net/rooms.gd -- tape
import { readFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
const [tape, server, code, site] = process.argv.slice(2)
const { ColyseusSocket } = await import(pathToFileURL(`${site}/apps/rooms/sdk/colyseus-socket.ts`).href)
const drives = JSON.parse(readFileSync(tape, 'utf8'))
let came = 0
for (const [i, drive] of drives.entries()) {
  const id = `crowd${i}seat00`, socket = new ColyseusSocket(`${server}/v1`), state = {}; let ahead = 0, told = -1
  const say = (d) => socket.send(JSON.stringify({ t: 'me', d }))
  socket.onopen = () => socket.send(JSON.stringify({ t: 'join', id, key: `${id}0123456789abcdef`, name: `Player ${i + 1}`, code, max: 20, game: process.env.GAME }))
  socket.onclose = ({ code: why }) => console.log(id, 'closed', why)
  const take = (m) => {
    if (Array.isArray(m)) return m.forEach(take)
    if (m.t === 'hello') { Object.assign(state, m.state); if (m.now) ahead = m.now - Date.now(); say({ look: { name: `Player ${i + 1}`, number: i + 10, livery: i % 12, style: i % 5 }, s: 1, t: 'mooresville', v: 2 }); console.log(++came, 'here') }
    if (m.t === 'state') { if (m.d) Object.assign(state, m.d); else state[m.k] = m.v }
  }
  socket.onmessage = ({ data }) => take(JSON.parse(data))
  setInterval(() => {
    const at = Date.now() + ahead - state.lights; if (!state.run || !(at > 0)) return
    const n = Math.min(Math.floor(at / 100), drive.length - 1); if (n === told) return; told = n
    const k = [...drive[n]]; k[0] = Math.round((state.lights + k[0]) % 1e9); say({ k, r: state.run, s: 0 })
  }, 100 + i % 5)
}
