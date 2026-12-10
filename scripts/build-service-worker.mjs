import { createHash } from 'node:crypto'
import { readFile, readdir, writeFile } from 'node:fs/promises'
import { join, relative, sep } from 'node:path'
import { fileURLToPath } from 'node:url'

const dist = new URL('../dist/', import.meta.url)
const distPath = fileURLToPath(dist)
const worker = await readFile(new URL('./service-worker.js', import.meta.url), 'utf8')
const files = (await readdir(dist, { recursive: true, withFileTypes: true }))
  .filter(entry => entry.isFile())
  .map(entry => relative(distPath, join(entry.parentPath, entry.name)).split(sep).join('/'))
  .sort()

const entries = await Promise.all(files.map(async path => {
  const bytes = await readFile(new URL(path, dist))
  return [path, 'sha256-' + createHash('sha256').update(bytes).digest('base64')]
}))
const precache = JSON.stringify(entries)
const revision = createHash('sha256').update(precache).update(worker).digest('hex').slice(0, 16)
await writeFile(new URL('sw.js', dist),
  `const revision = ${JSON.stringify(revision)}\nconst precache = ${precache}\n\n${worker}`,
)
