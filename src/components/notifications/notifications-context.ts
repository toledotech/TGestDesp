import { createContext, useContext } from 'react'
import type { useNotifications } from '@/hooks/useNotifications'

export const NotificationsContext = createContext<ReturnType<typeof useNotifications> | undefined>(undefined)

export const useNotificationsContext = () => {
  const context = useContext(NotificationsContext)
  if (context === undefined) {
    throw new Error('useNotificationsContext must be used within a NotificationsProvider')
  }
  return context
}
