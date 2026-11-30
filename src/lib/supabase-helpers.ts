import type { Json } from '@/integrations/supabase/types'

// O tipo gerado do INSERT exige empresa_id (e numero_protocolo em processos), mas os
// triggers set_empresa_id_from_user e generate_protocolo preenchem esses campos no banco.
// Este é o único ponto onde eles são omitidos; `K` lista os campos extras de trigger.
export function semEmpresaId<T extends { empresa_id?: string | null }, K extends keyof T = never>(
  row: Omit<T, 'empresa_id' | K>
): T {
  return row as unknown as T
}

// Colunas jsonb chegam e saem do Supabase como Json; o app trabalha com tipos próprios.
export function toJson(value: unknown): Json {
  return value as Json
}

export function fromJson<T>(value: Json | null | undefined): T {
  return value as T
}
