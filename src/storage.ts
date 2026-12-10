import { startStudy, updateStudy } from './learning'
import type { StudyAction, StudyState, Word } from './learning'

export async function saveStudy(words: readonly Word[], action?: StudyAction): Promise<StudyState> {
  const db = await new Promise<IDBDatabase>((resolve, reject) => {
    const request = indexedDB.open('flash-learn', 1)
    request.onupgradeneeded = () => request.result.createObjectStore('study')
    request.onsuccess = () => resolve(request.result)
    request.onerror = () => reject(request.error)
  })

  try {
    return await new Promise<StudyState>((resolve, reject) => {
      const transaction = db.transaction('study', 'readwrite')
      const store = transaction.objectStore('study')
      const key = 'current'
      const request = store.get(key)
      let state: StudyState

      request.onsuccess = () => {
        const initial = startStudy(words, request.result as StudyState | undefined)
        state = action ? updateStudy(words, initial, action) : initial
        store.put(state, key)
      }
      transaction.oncomplete = () => resolve(state)
      transaction.onabort = () => reject(transaction.error)
    })
  } finally {
    db.close()
  }
}
