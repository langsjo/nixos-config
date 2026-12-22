{
  pkgs,
  ...
}:
{
  imports = [
    ./plugins
    ./settings
  ];
  luaLoader.enable = true;
  performance = {
    byteCompileLua = {
      enable = true;
      plugins = true;
      nvimRuntime = true;
    };
    combinePlugins.enable = true;
  };
  extraConfigLua = builtins.readFile ./kitty-navigation.lua;

  colorschemes = {
    tokyonight = {
      enable = true;
      settings.style = "night";
    };
  };

  globals = {
    mapleader = ",";
    maplocalleader = ",";

    have_nerd_font = true;
  };

  opts = {
    mouse = "a";
    showmode = false;
    wrap = false;
    textwidth = 100;
    undofile = true;
    hlsearch = true;
    title = true;
    inccommand = "split"; # preview search and replace
    signcolumn = "yes"; # stops screen from shifting when lsp errors load

    updatetime = 1000; # milliseconds of inaction till swap file is written
    timeoutlen = 500; # milliseconds till which-key pops up

    number = true;
    relativenumber = true;

    splitright = true;
    splitbelow = true;

    expandtab = true;
    tabstop = 4;
    softtabstop = 4;
    shiftwidth = 4;
    breakindent = true;

    ignorecase = true;
    smartcase = true;

    list = true;
    listchars.__raw = "{ tab = '» ', trail = '·', nbsp = '␣' }";

    cursorline = true;
    scrolloff = 10; # lines to keep on top/bottom of screen while scrolling
  };

  lsp.luaConfig.content = ''
    vim.lsp.config('*', {
      root_markers = { '.git', '.envrc', '*.nix' },
    })
  '';

  keymaps = [
    {
      mode = "n";
      key = "<Esc>";
      action = "<cmd>noh<CR>";
    }
    # Move selected lines up/down
    {
      mode = "v";
      key = "J";
      action = ":m '>+1<CR>gv=gv";
    }
    {
      mode = "v";
      key = "K";
      action = ":m '<-2<CR>gv=gv";
    }

    {
      mode = [
        "n"
        "v"
      ];
      key = "j";
      action = "gj";
    }
    {
      mode = [
        "n"
        "v"
      ];
      key = "k";
      action = "gk";
    }

    # Tab related binds
    {
      mode = "n";
      key = "H";
      action = "<cmd>tabprevious<cr>";
    }
    {
      mode = "n";
      key = "L";
      action = "<cmd>tabnext<cr>";
    }
    {
      mode = "n";
      key = "<C-Right>";
      action = "<cmd>+tabm<cr>";
    }
    {
      mode = "n";
      key = "<C-Left>";
      action = "<cmd>-tabm<cr>";
    }
    {
      mode = "n";
      key = "<PageUp>";
      action = "<C-w>>";
    }
    {
      mode = "n";
      key = "<PageDown>";
      action = "<C-w><";
    }
  ];

  plugins = {
    web-devicons.enable = true; # icons for plugins
    sleuth.enable = true; # detect tabsize automatically

    todo-comments = {
      enable = true;
      settings = {
        signs = false;
      };
    };
  };

  extraPlugins = with pkgs.vimPlugins; [
    nvim-web-devicons # more icons
  ];

  extraConfigLuaPre = ''
    if vim.g.have_nerd_font then
      require('nvim-web-devicons').setup {}
    end
  '';

  autoGroups = {
    highlight-yank = {
      clear = true;
    };
  };

  autoCmd = [
    {
      event = [ "TextYankPost" ];
      desc = "Highlight when yanking text";
      group = "highlight-yank";

      callback.__raw = ''
        function()
          vim.hl.hl_op()
        end
      '';
    }
  ];

  files = {
    "ftplugin/nix.lua".opts = {
      tabstop = 2;
      softtabstop = 2;
      shiftwidth = 2;
    };
    "after/ftplugin/markdown.lua".opts = {
      tabstop = 2;
      softtabstop = 2;
      shiftwidth = 2;
    };
  };
}
