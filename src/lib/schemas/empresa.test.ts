import { describe, expect, it } from "vitest";
import { empresaSchema } from "./empresa";

describe("empresaSchema", () => {
  it("aceita só o nome e aplica a cor padrão", () => {
    const r = empresaSchema.safeParse({ nome_empresa: "K Despachante" });
    expect(r.success).toBe(true);
    if (r.success) expect(r.data.cor_tema).toBe("#2563eb");
  });

  it("exige o nome da empresa", () => {
    const r = empresaSchema.safeParse({ nome_empresa: "" });
    expect(r.success).toBe(false);
    if (!r.success) expect(r.error.issues[0].message).toBe("Nome da empresa é obrigatório");
  });

  it("aceita e-mail válido e e-mail vazio", () => {
    expect(empresaSchema.safeParse({ nome_empresa: "A", email: "contato@empresa.com" }).success).toBe(true);
    expect(empresaSchema.safeParse({ nome_empresa: "A", email: "" }).success).toBe(true);
  });

  it("rejeita e-mail inválido", () => {
    expect(empresaSchema.safeParse({ nome_empresa: "A", email: "nao-e-email" }).success).toBe(false);
  });

  it("mantém a cor informada", () => {
    const r = empresaSchema.safeParse({ nome_empresa: "A", cor_tema: "#ff0000" });
    expect(r.success && r.data.cor_tema).toBe("#ff0000");
  });
});
