import { describe, expect, it } from "vitest";
import { DEFAULT_PERMISSIONS, type UserRole } from "./usePermissions";

const papeis: UserRole[] = ["super_admin", "admin", "gerente", "funcionario", "usuario"];
const modulos = ["processos", "clientes", "financeiro", "relatorios", "configuracoes"] as const;

// Estes conjuntos espelham os que a função admin_create_user grava no banco.
describe("permissões padrão por papel", () => {
  it("super_admin e admin podem tudo", () => {
    for (const papel of ["super_admin", "admin"] as const) {
      for (const modulo of modulos) {
        expect(DEFAULT_PERMISSIONS[papel][modulo]).toEqual({ read: true, write: true, delete: true });
      }
    }
  });

  it("só admin e super_admin podem excluir", () => {
    for (const papel of ["gerente", "funcionario", "usuario"] as const) {
      for (const modulo of modulos) {
        expect(DEFAULT_PERMISSIONS[papel][modulo].delete).toBe(false);
      }
    }
  });

  it("só admin e super_admin alteram configurações", () => {
    for (const papel of ["gerente", "funcionario", "usuario"] as const) {
      expect(DEFAULT_PERMISSIONS[papel].configuracoes.write).toBe(false);
    }
  });

  it("gerente vê financeiro e relatórios, mas não altera", () => {
    expect(DEFAULT_PERMISSIONS.gerente.financeiro).toEqual({ read: true, write: false, delete: false });
    expect(DEFAULT_PERMISSIONS.gerente.relatorios).toEqual({ read: true, write: false, delete: false });
  });

  it("funcionário lança no financeiro mas não vê relatórios", () => {
    expect(DEFAULT_PERMISSIONS.funcionario.financeiro).toEqual({ read: false, write: true, delete: false });
    expect(DEFAULT_PERMISSIONS.funcionario.relatorios.read).toBe(false);
  });

  it("usuário só lê processos e clientes", () => {
    expect(DEFAULT_PERMISSIONS.usuario.processos).toEqual({ read: true, write: false, delete: false });
    expect(DEFAULT_PERMISSIONS.usuario.clientes).toEqual({ read: true, write: false, delete: false });
    expect(DEFAULT_PERMISSIONS.usuario.financeiro.read).toBe(false);
  });

  it("todo papel define todos os módulos", () => {
    for (const papel of papeis) {
      expect(Object.keys(DEFAULT_PERMISSIONS[papel]).sort()).toEqual([...modulos].sort());
    }
  });
});
