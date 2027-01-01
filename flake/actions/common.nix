{inputs, ...}: {
  imports = [
    inputs.actions-nix.flakeModules.default
  ];

  _module.args = rec {
    # Action pins shared from infra-nixCfg; bump them there, then update this input.
    ghaPins = import (inputs.infra-nixCfg + "/lib/gha-pins.nix");
    common-on = rec {
      push = {
        branches = ["master"];
        paths = [
          "flake.nix"
          "flake.lock"
          "flake/**"
        ];
      };
      pull_request = push;
      workflow_dispatch = {};
    };
    common-permissions = {
      contents = "write";
      id-token = "write";
    };
    # Match GitHub's official Actions bot identity for both author and committer
    # so git-auto-commit-action does not default commit_author to github.actor.
    gitAutoCommitBot = {
      commit_author = "github-actions[bot] <41898282+github-actions[bot]@users.noreply.github.com>";
      commit_user_name = "github-actions[bot]";
      commit_user_email = "41898282+github-actions[bot]@users.noreply.github.com";
    };
    # Serialize asset-committing workflows so scheduled runs don't race on master.
    assetsConcurrency = {
      group = "profile-assets";
      cancel-in-progress = false;
    };
    common-actions = [
      {
        name = "Checkout repo";
        uses = ghaPins.checkout;
        "with" = {
          fetch-depth = 1;
          persist-credentials = false;
        };
      }
      {
        name = "Install Nix";
        uses = ghaPins.nixQuickInstall;
      }
      {
        name = "Magic Nix Cache(Use GitHub Actions Cache)";
        uses = ghaPins.magicNixCache;
        "with".use-flakehub = false;
      }
    ];
  };

  flake.actions-nix = {
    pre-commit.enable = true;
    defaultValues = {
      jobs = {
        runs-on = "ubuntu-latest";
        timeout-minutes = 30;
      };
    };
  };
}
