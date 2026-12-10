export async function registerAppWorker(onUpdate: () => void) {
  if (!import.meta.env.PROD || !('serviceWorker' in navigator)) return

  const workers = navigator.serviceWorker
  let controlled = Boolean(workers.controller)
  workers.addEventListener('controllerchange', () => {
    if (controlled) onUpdate()
    controlled = Boolean(workers.controller)
  })

  try {
    const url = new URL(import.meta.env.BASE_URL + 'sw.js', document.baseURI)
    const registration = await workers.register(url, { updateViaCache: 'none' })
    const checkForUpdate = () => {
      if (!document.hidden && navigator.onLine) {
        void registration.update().catch(() => {})
      }
    }
    checkForUpdate()
    document.addEventListener('visibilitychange', checkForUpdate)
    window.addEventListener('online', checkForUpdate)
    window.addEventListener('pageshow', checkForUpdate)
    window.setInterval(checkForUpdate, 30 * 60 * 1000)
  } catch (error) {
    console.warn('Flash Learn could not register offline support.', error)
  }
}
