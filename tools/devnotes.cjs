// The agent reads the picture, diagnoses the bug, edits and tests. This helper
// owns the queue and commit so a second session cannot claim the same work.
const fs = require('node:fs')
const path = require('node:path')
const {execFileSync} = require('node:child_process')

process.chdir(path.resolve(__dirname, '..'))
const dir = '.devnotes'
const idPattern = /^\d{8}-\d{6}-\d{3}-[0-9a-f]{8}$/
const lock = path.join(dir, '.lock')

function git(args, input) {
  return execFileSync('git', ['--literal-pathspecs', ...args], {
    input, encoding: 'utf8', windowsHide: true, stdio: ['pipe', 'pipe', 'pipe']
  })
}

function read(id) {
  if (!idPattern.test(id)) throw Error('Invalid note ID')
  const file = path.join(dir, id + '.json')
  if (!fs.lstatSync(file).isFile()) throw Error('Expected a regular file at ' + file)
  const item = JSON.parse(fs.readFileSync(file, 'utf8'))
  if (item.id !== id || item.screenshot !== id + '.png' ||
      !['pending', 'processing', 'processed'].includes(item.status) ||
      typeof item.note !== 'string' || !item.note.trim() || /[\r\n\0]/.test(item.note)) {
    throw Error('Invalid note in ' + file)
  }
  return item
}

function save(item) {
  const file = path.join(dir, item.id + '.json')
  const tmp = file + '.' + process.pid + '.tmp'
  fs.writeFileSync(tmp, JSON.stringify(item, null, 2) + '\n', {flag: 'wx'})
  fs.renameSync(tmp, file)
  return item
}

// A kill between Git's commit and our JSON rename must never repeat the fix.
function recover(item) {
  const entry = git(['log', '--all', '-1', '--format=%H%x00%s%x00%cI', '--grep=^Devnote: ' + item.id + '$'])
  if (!entry) return false
  const [commit, summary, processed_at] = entry.trimEnd().split('\0')
  delete item.protected_paths
  return save({...item, status: 'processed', commit, summary, processed_at})
}

function changes() {
  const status = git(['status', '--porcelain=v1', '-z', '--no-renames', '--untracked-files=all'])
  return new Map(status.split('\0').filter(Boolean).map(line => [line.slice(3), line.slice(0, 2)]))
}

function next() {
  const notes = fs.readdirSync(dir).filter(f => f.endsWith('.json') && idPattern.test(f.slice(0, -5)))
    .sort().map(f => read(f.slice(0, -5)))
  for (const item of notes) {
    if (item.status === 'processing' && !recover(item)) {
      throw Error('Already processing ' + item.id + '. Finish it or explicitly retry an abandoned claim.')
    }
  }
  for (const item of notes) {
    if (item.status !== 'pending' || recover(item)) continue
    const screenshot_path = path.resolve(dir, item.screenshot)
    const image = fs.lstatSync(screenshot_path)
    if (!image.isFile() || !image.size) throw Error('Invalid screenshot for ' + item.id)
    item.status = 'processing'
    save({...item, protected_paths: [...changes().keys()]})
    return {...item, screenshot_path}
  }
  return {status: 'empty'}
}

function finish(item, summary, separator, ...files) {
  if (!summary?.trim() || /[\r\n\0]/.test(summary) || separator !== '--' || !files.length) {
    throw Error('Use finish <id> "<one-line summary>" -- <reviewed file paths...>')
  }
  const dirty = changes()
  const added = []
  for (const file of files) {
    // Require exact Git paths, never directories, globs, ignored files or a
    // pre-existing edit. --literal-pathspecs also disables Git pathspec magic.
    if (!dirty.has(file) || /^\.devnotes\//i.test(file) || item.protected_paths.includes(file)) {
      throw Error('Expected a changed file that was clean when claimed: ' + file)
    }
    const state = dirty.get(file)
    if (state === '??') added.push(file)
    else if (!state.includes(' ')) throw Error('Review partially staged changes in ' + file)
  }
  if (added.length) git(['add', '--intent-to-add', '--', ...added])
  const message = summary.trim() + '\n\nNote: ' + item.note + '\n\nDevnote: ' + item.id + '\n'
  git(['commit', '--only', '--cleanup=verbatim', '-F', '-', '--', ...files], message)
  const done = recover(item)
  if (!done) throw Error('Commit made but its Devnote trailer is missing. Inspect Git history before continuing.')
  return done
}

function run(command, id, ...args) {
  if (command === 'next' && !id) return next()
  if (!['finish', 'retry'].includes(command)) throw Error('Expected next, finish or retry')
  const item = read(id)
  if (item.status !== 'processing') throw Error('Note is not claimed: ' + id)
  const done = recover(item)
  if (done) return done
  if (command === 'finish') return finish(item, ...args)
  delete item.protected_paths
  return save({...item, status: 'pending'})
}

function main() {
  if (!fs.existsSync(dir)) fs.mkdirSync(dir)
  if (!fs.lstatSync(dir).isDirectory()) throw Error('Expected a local .devnotes directory')
  // Serialize short CLI transactions. The JSON claim persists between calls.
  try {
    fs.mkdirSync(lock)
  } catch (error) {
    if (error.code !== 'EEXIST') throw error
    throw Error('Processor busy. Only remove an empty .devnotes/.lock after confirming the helper stopped.')
  }
  try {
    console.log(JSON.stringify(run(...process.argv.slice(2)), null, 2))
  } finally {
    fs.rmdirSync(lock)
  }
}

try {
  main()
} catch (error) {
  console.error(error.message)
  process.exitCode = 1
}
