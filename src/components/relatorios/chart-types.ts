// Props que o recharts entrega ao conteúdo customizado do tooltip.
export interface EntradaTooltip<T = unknown> {
  name?: string
  dataKey?: string
  value?: number
  color?: string
  payload: T
}

export interface PropsTooltip<T = unknown> {
  active?: boolean
  payload?: EntradaTooltip<T>[]
  label?: string | number
}

// Props que o recharts entrega ao label customizado das fatias do gráfico de pizza.
export interface PropsLabelPizza {
  cx?: number
  cy?: number
  midAngle?: number
  innerRadius?: number
  outerRadius?: number
  percent?: number
}
