// Run with Node.js after building records.wasm. No npm packages required.
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'

const bytes = await readFile(process.argv[2] ?? 'records.wasm')
const module = await WebAssembly.compile(bytes)
assert.deepEqual(WebAssembly.Module.imports(module), [], 'unexpected host imports')
const { exports: api } = await WebAssembly.instantiate(module)
api.__wasm_call_ctors?.()

// A different algorithm serves as the reference. Latin-1 preserves each byte.
function reference(input) {
  const parts = input.toString('latin1').split(/\r\n?|\n/)
  return BigInt(parts.length - (parts.at(-1) === '' ? 1 : 0))
}

function compare(input) {
  // Keep a valid pointer even when the logical length is zero.
  const size = Math.max(1, input.length)
  const ptr = api.blood_alloc(size, 16) >>> 0
  assert.notEqual(ptr, 0, 'allocation failed')
  try {
    new Uint8Array(api.memory.buffer, ptr, input.length).set(input)
    const actual = api.count_records(ptr, input.length)
    assert.equal(actual, reference(input), `input begins ${input.subarray(0, 32).toString('hex')}`)
  } finally {
    api.blood_free(ptr, size)
  }
}

// Exhaust all sequences through length five over data, CR, LF and NUL.
let cases = 0
function visit(prefix) {
  compare(Buffer.from(prefix))
  cases++
  if (prefix.length < 5) {
    for (const byte of [65, 13, 10, 0]) visit([...prefix, byte])
  }
}
visit([])
for (const input of [Buffer.from('雪\r\n🌱'), Buffer.from([255, 10, 128]),
                     Buffer.from('x\r\n'.repeat(100000)), Buffer.from('after growth')]) {
  compare(input)
  cases++
}
console.log(`${cases} comparisons passed, no Wasm imports`)
