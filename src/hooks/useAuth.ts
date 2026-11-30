import { useContext } from 'react'
import { AuthContext, type AuthContextData } from '@/contexts/auth-context'

// O estado de autenticação é compartilhado via Context (único listener por sessão).
export const useAuth = (): AuthContextData => {
  const context = useContext(AuthContext)
  if (context === undefined) {
    throw new Error('useAuth deve ser usado dentro de um AuthProvider')
  }
  return context
}
