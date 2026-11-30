import { ReactNode } from "react"
import { useNotifications } from "@/hooks/useNotifications"
import { NotificationsContext } from "./notifications-context"


interface NotificationsProviderProps {
  children: ReactNode
}

export const NotificationsProvider = ({ children }: NotificationsProviderProps) => {
  const notifications = useNotifications()

  return (
    <NotificationsContext.Provider value={notifications}>
      {children}
    </NotificationsContext.Provider>
  )
}
