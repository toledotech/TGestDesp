import { createContext } from 'react'
import type { Session, User } from '@supabase/supabase-js'

export interface AuthContextData {
  user: User | null
  session: Session | null
  loading: boolean
  signUp: (email: string, password: string, displayName?: string) => Promise<{ data?: unknown; error: unknown }>
  signIn: (email: string, password: string) => Promise<{ data?: unknown; error: unknown }>
  signOut: () => Promise<{ error: unknown }>
  resetPassword: (email: string) => Promise<{ error: unknown }>
  updatePassword: (newPassword: string) => Promise<{ error: unknown }>
}

export const AuthContext = createContext<AuthContextData | undefined>(undefined)
