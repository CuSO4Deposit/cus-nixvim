{
  pkgs,
  racketLanguageServer,
  agdaliciousNvim,
  ...
}:

let
  wakatimeCli = pkgs.writeShellApplication {
    name = "wakatime-cli-lagda";
    text = ''
      realCli="''${WAKATIME_CLI:-$HOME/.wakatime/wakatime-cli}"
      if [ ! -x "$realCli" ]; then
        realCli="$(type -P wakatime-cli || true)"
      fi
      if [ -z "$realCli" ] || [ ! -x "$realCli" ]; then
        echo "wakatime-cli not found" >&2
        exit 1
      fi

      entity=""
      previous=""
      for argument in "$@"; do
        if [ "$previous" = "--entity" ]; then
          entity="$argument"
        fi
        previous="$argument"
      done

      case "$entity" in
        *.agda | *.lagda*)
          exec "$realCli" "$@" --language Agda
          ;;
      esac

      exec "$realCli" "$@"
    '';
  };
in
{
  autoCmd = [
    {
      command = "set filetype=markdown";
      event = [
        "BufNewFile"
        "BufRead"
      ];
      pattern = [ "*.Avante" ];
    }
  ];

  colorschemes.tokyonight = {
    enable = true;
    settings = {
      cache = true;
      style = "night";
    };
  };

  extraConfigLua = ''
    require("agdalicious").setup({})

    local function agda_action(title)
      return function()
        vim.lsp.buf.code_action({
          apply = true,
          filter = function(a)
            return a.title == title
          end,
        })
      end
    end

    vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
      pattern = { "*.agda", "*.lagda", "*.lagda.*" },
      callback = function(ev)
        vim.keymap.set("n", "<leader>c", agda_action("Case split"), {
          buffer = ev.buf,
          desc = "Agda: case split",
        })
        vim.keymap.set("n", "<leader>r", agda_action("Refine"), {
          buffer = ev.buf,
          desc = "Agda: refine",
        })
        vim.keymap.set("n", "<leader>i", function()
          require("agdalicious.infoview").toggle()
        end, { buffer = ev.buf, desc = "Agda: infoview" })
      end,
    })
  '';

  imports = [
    ./files.nix
  ];

  globals = {
    mapleader = " ";
    wakatime_CLIPath = "${wakatimeCli}/bin/wakatime-cli-lagda";
  };

  opts = {
    ambiwidth = "double"; # show east asian char as double width
    autochdir = true; # auto change shell dir when file changes
    autoindent = true;
    cindent = true;
    clipboard = "unnamed"; # use register "+"
    cursorcolumn = true; # highlight current column
    cursorline = true; # highlight current line
    expandtab = true; # input spaces instead of tabs
    list = true; # show trailing characters etc.
    listchars = "tab:>-,trail:-";
    mouse = ""; # disable mouse
    number = true; # show line number
    relativenumber = true; # show line number relative to cursor
    ruler = true; # show line and column number of cursor
    shiftwidth = 4; # tabstop
    tabstop = 4;
    title = true;
  };

  plugins =
    let
      path = ./plugins;
      pluginNames = [
        "autoclose"
        "cmp"
        "cmp-buffer"
        "cmp-nvim-lsp"
        "cmp-path"
        "cmp_luasnip"
        "comment"
        "illuminate"
        "indent-blankline"
        "lsp"
        "lspkind"
        "lualine"
        "luasnip"
        "minuet"
        "nvim-surround"
        "rainbow-delimiters"
        "telescope"
        "typst-vim"
        "treesitter"
        "wakatime"
        "web-devicons" # for telescope
        "which-key"
        "zig"
      ];
    in
    builtins.listToAttrs (
      map (name: {
        name = name;
        value =
          if name == "lsp" then
            import "${path}/${name}.nix" { inherit racketLanguageServer; }
          else
            import "${path}/${name}.nix";
      }) pluginNames
    );

  extraPackages = with pkgs; [
    protobuf
  ];

  extraPlugins = with pkgs.vimPlugins; [
    vim-beancount
    cmp-beancount
    agdaliciousNvim
  ];
}
