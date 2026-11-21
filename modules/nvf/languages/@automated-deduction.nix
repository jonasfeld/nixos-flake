{
  lib,
  pkgs,
  ...
}: {
  vim = {
    lsp.servers.dolmenls = {
      enable = true;
      cmd = [(lib.getExe' pkgs.ocamlPackages.dolmen_lsp "dolmenls")];
      filetypes = ["smt2"];
      root_markers = [".git"];
    };
    luaConfigRC.smt2-filetype = ''
      vim.filetype.add({ extension = { smt2 = "smt2" } })
    '';
    autocmds = [
      {
        event = ["FileType"];
        pattern = ["smt2"];
        desc = "SMT-LIB highlighting and comments";
        command = "setlocal syntax=lisp commentstring=;%s";
      }
    ];
  };
}
