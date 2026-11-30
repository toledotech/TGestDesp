import { describe, expect, it } from "vitest";
import { PLANO_LIMITE_PROCESSOS, getFluxoCaixa, getPlanoLimite, getReceitasDespesas } from "./usePlanLimits";

describe("limites de processos por plano", () => {
  it("segue a tabela de planos", () => {
    expect(PLANO_LIMITE_PROCESSOS).toEqual({
      Freemium: 25,
      Básico: 50,
      Premium: 200,
      Enterprise: null,
      ETERNAL: null,
    });
  });

  it("planos Enterprise e ETERNAL são ilimitados", () => {
    expect(getPlanoLimite("Enterprise")).toBeNull();
    expect(getPlanoLimite("ETERNAL")).toBeNull();
  });

  it("plano desconhecido não bloqueia o usuário", () => {
    expect(getPlanoLimite("PlanoNovo")).toBeNull();
    expect(getPlanoLimite("toString")).toBeNull();
  });
});

describe("acesso a relatórios por plano", () => {
  it("Fluxo de Caixa começa no Básico", () => {
    expect(getFluxoCaixa("Freemium")).toBe(false);
    expect(getFluxoCaixa("Básico")).toBe(true);
    expect(getFluxoCaixa("Premium")).toBe(true);
  });

  it("Receitas vs Despesas começa no Premium", () => {
    expect(getReceitasDespesas("Freemium")).toBe(false);
    expect(getReceitasDespesas("Básico")).toBe(false);
    expect(getReceitasDespesas("Premium")).toBe(true);
    expect(getReceitasDespesas("ETERNAL")).toBe(true);
  });

  it("plano desconhecido tem acesso total", () => {
    expect(getFluxoCaixa("PlanoNovo")).toBe(true);
    expect(getReceitasDespesas("PlanoNovo")).toBe(true);
  });
});
