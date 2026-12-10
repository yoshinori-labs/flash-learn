export const categories = {
  all: '全部',
  kanji: '日语汉字词',
  loanword: '日语外来语',
  phrase: '日语短语',
} as const

export type Category = keyof typeof categories

export interface Word {
  id: string
  language: string
  category: Exclude<Category, 'all'>
  text: string
  reading: string
  meaning: string
}

export interface StudyState {
  category: Category
  learned: string[]
  queue: string[]
}

export type StudyAction =
  | { type: 'category'; category: Category }
  | { type: 'learn' | 'next' | 'restore'; id: string }

function available(words: readonly Word[], state: StudyState) {
  return words.filter(word =>
    (state.category === 'all' || word.category === state.category)
    && !state.learned.includes(word.id),
  ).map(word => word.id)
}

function newRound(words: readonly Word[], state: StudyState, previous?: string) {
  const queue = available(words, state)
  for (let i = queue.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1))
    ;[queue[i], queue[j]] = [queue[j], queue[i]]
  }
  if (queue.length > 1 && queue[0] === previous) {
    const j = 1 + Math.floor(Math.random() * (queue.length - 1))
    ;[queue[0], queue[j]] = [queue[j], queue[0]]
  }
  return { ...state, queue }
}

export function startStudy(words: readonly Word[], saved?: StudyState): StudyState {
  const state = saved ?? { category: 'all', learned: [], queue: [] }
  const eligible = new Set(available(words, state))
  const queue = [...new Set(state.queue)].filter(id => eligible.has(id))
  return queue.length ? { ...state, queue } : newRound(words, state)
}

export function updateStudy(words: readonly Word[], state: StudyState, action: StudyAction): StudyState {
  if (action.type === 'category') {
    return action.category === state.category
      ? state
      : newRound(words, { ...state, category: action.category })
  }

  if (action.type === 'restore') {
    if (!state.learned.includes(action.id)) return state
    const learned = state.learned.filter(id => id !== action.id)
    const restored = { ...state, learned }
    return available(words, restored).includes(action.id)
      ? { ...restored, queue: [...state.queue, action.id] }
      : restored
  }

  if (state.queue[0] !== action.id) return state
  const learned = action.type === 'learn' ? [...state.learned, action.id] : state.learned
  const next = { ...state, learned, queue: state.queue.slice(1) }
  return next.queue.length ? next : newRound(words, next, action.id)
}
