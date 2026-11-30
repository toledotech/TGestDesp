export function getErrorMessage(error: unknown, fallback = 'Erro inesperado'): string {
  if (error instanceof Error) return error.message
  // Erros do Supabase (PostgrestError, AuthError) chegam como objeto com `message`
  if (typeof error === 'object' && error !== null && 'message' in error && typeof error.message === 'string') {
    return error.message
  }
  return fallback
}
