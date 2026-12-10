import { useEffect, useState } from 'react'
import { createRoot } from 'react-dom/client'
import { categories } from './learning'
import type { Category, StudyAction, StudyState, Word } from './learning'
import { saveStudy } from './storage'
import { registerAppWorker } from './pwa'
import vocabulary from './words.json'
import './style.css'

const words = vocabulary as Word[]
const pages = { study: '学习', categories: '分类', learned: '已学会' } as const
type Page = keyof typeof pages

function WordDetails({ word }: { word: Word }) {
  return <>
    <p className="reading" lang={word.language}>{word.reading}</p>
    <p>{word.meaning}</p>
  </>
}

function App() {
  const [page, setPage] = useState<Page>('study')
  const [state, setState] = useState<StudyState>()
  const [revealed, setRevealed] = useState(false)
  const [busy, setBusy] = useState(true)
  const [error, setError] = useState('')
  const [updateReady, setUpdateReady] = useState(false)

  useEffect(() => {
    void load()
    void registerAppWorker(() => setUpdateReady(true))
  }, [])

  useEffect(() => {
    if (updateReady && !busy) window.location.reload()
  }, [updateReady, busy])

  async function load() {
    setBusy(true)
    setError('')
    try {
      setState(await saveStudy(words))
    } catch {
      setError('无法读取本地学习记录，请重试。')
    } finally {
      setBusy(false)
    }
  }

  async function apply(action: StudyAction) {
    setBusy(true)
    setError('')
    try {
      setState(await saveStudy(words, action))
      setRevealed(false)
      if (action.type === 'category') setPage('study')
    } catch {
      setError('无法保存学习记录，请重试。')
    } finally {
      setBusy(false)
    }
  }

  const current = words.find(word => word.id === state?.queue[0])
  return <div className="app">
    <header><span>Flash Learn</span><span lang="ja">日本語</span></header>
    <main className={page === 'study' ? 'study' : 'collection'}>
      {error && <p className="error" role="alert">{error}</p>}
      {!state && (busy ? <p role="status">正在读取学习记录…</p> : <button onClick={() => void load()}>重试</button>)}
      {state && page === 'study' && <>
        <p className="category">{categories[state.category]}</p>
        {current ? <>
          <section className="prompt" aria-live="polite">
            <h1 lang={current.language}>{current.text}</h1>
            <button className="reveal" aria-expanded={revealed} onClick={() => setRevealed(!revealed)}>
              {revealed ? '隐藏读音和释义' : '查看读音和释义'}
            </button>
            <div className="details">{revealed && <WordDetails word={current} />}</div>
          </section>
          <div className="actions">
            <button className="primary" disabled={busy} onClick={() => void apply({ type: 'learn', id: current.id })}>已学会</button>
            <button disabled={busy} onClick={() => void apply({ type: 'next', id: current.id })}>下一个</button>
          </div>
        </> : <section className="prompt" role="status">
          <h1 className="complete">本分类已学完</h1>
          <p>可以在「分类」中继续学习其他词汇。</p>
        </section>}
      </>}
      {state && page === 'categories' && <>
        <h1>分类</h1>
        <ul className="category-list">
          {(Object.keys(categories) as Category[]).map(category => <li key={category}>
            <button disabled={busy} aria-current={state.category === category ? 'true' : undefined}
              onClick={() => void apply({ type: 'category', category })}>
              {categories[category]}<span aria-hidden="true">{state.category === category ? '✓' : '›'}</span>
            </button>
          </li>)}
        </ul>
      </>}
      {state && page === 'learned' && <>
        <h1>已学会</h1>
        {state.learned.length === 0 && <p>还没有已学会的词汇。</p>}
        <ul className="learned-list">
          {words.filter(word => state.learned.includes(word.id)).map(word => <li key={word.id}>
            <div>
              <h2 lang={word.language}>{word.text}</h2>
              <WordDetails word={word} />
            </div>
            <button aria-label={`恢复待学习：${word.text}`} disabled={busy}
              onClick={() => void apply({ type: 'restore', id: word.id })}>恢复待学习</button>
          </li>)}
        </ul>
      </>}
    </main>
    <nav aria-label="底部导航">
      {(Object.keys(pages) as Page[]).map(item =>
        <button key={item} disabled={busy} aria-current={page === item ? 'page' : undefined}
          onClick={() => { setPage(item); setRevealed(false) }}>{pages[item]}</button>,
      )}
    </nav>
  </div>
}

createRoot(document.getElementById('root')!).render(<App />)
