import { describe, expect, it } from "vitest";
import { calcularStatusPrazo } from "./usePrazos";

// Meio-dia local evita que o fuso horário mude o dia da data de referência.
const hoje = new Date(2026, 10, 30, 12, 0, 0);
const emDias = (n: number) => new Date(2026, 10, 30 + n, 12, 0, 0).toISOString();

describe("calcularStatusPrazo", () => {
  it("prazo de hoje", () => {
    expect(calcularStatusPrazo(emDias(0), hoje)).toEqual({ dias_restantes: 0, status_prazo: "hoje" });
  });

  it("prazo de ontem está vencido", () => {
    expect(calcularStatusPrazo(emDias(-1), hoje)).toEqual({ dias_restantes: -1, status_prazo: "vencido" });
  });

  it("de 1 a 7 dias é próximo", () => {
    expect(calcularStatusPrazo(emDias(1), hoje).status_prazo).toBe("proximo");
    expect(calcularStatusPrazo(emDias(7), hoje).status_prazo).toBe("proximo");
  });

  it("mais de 7 dias é normal", () => {
    expect(calcularStatusPrazo(emDias(8), hoje)).toEqual({ dias_restantes: 8, status_prazo: "normal" });
  });

  it("prazo ausente conta como vencido", () => {
    expect(calcularStatusPrazo(null, hoje).status_prazo).toBe("vencido");
  });
});
