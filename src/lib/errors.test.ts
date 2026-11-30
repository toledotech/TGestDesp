import { describe, expect, it } from "vitest";
import { getErrorMessage } from "./errors";

describe("getErrorMessage", () => {
  it("lê a mensagem de um Error", () => {
    expect(getErrorMessage(new Error("falhou"))).toBe("falhou");
  });

  it("lê a mensagem de erros do Supabase, que são objetos simples", () => {
    expect(getErrorMessage({ message: "violates row-level security policy", code: "42501" })).toBe(
      "violates row-level security policy"
    );
  });

  it("usa o texto padrão quando não há mensagem", () => {
    expect(getErrorMessage(undefined)).toBe("Erro inesperado");
    expect(getErrorMessage(null)).toBe("Erro inesperado");
    expect(getErrorMessage("texto solto")).toBe("Erro inesperado");
    expect(getErrorMessage({ message: 42 })).toBe("Erro inesperado");
  });

  it("aceita um texto padrão próprio", () => {
    expect(getErrorMessage({}, "Erro ao salvar")).toBe("Erro ao salvar");
  });
});
