{
  ghaPins,
  gitAutoCommitBot,
  assetsConcurrency,
  ...
}: {
  # Imgbot only opens pull requests and has no commit-to-default-branch mode.
  # Optimize generated SVGs in place and commit them with the same
  # auto-commit action the other asset workflows use.
  flake.actions-nix.workflows.".github/workflows/optimize-images.yml" = {
    name = "Optimize Images";
    concurrency = assetsConcurrency;
    on = {
      schedule = [{cron = "45 * * * *";}]; # hourly, after metrics and stats cards
      workflow_dispatch = {};
    };
    jobs.optimize-images-job = {
      name = "Optimizes SVG assets";
      permissions.contents = "write";
      steps = [
        {
          name = "Checkout repo";
          uses = ghaPins.checkout;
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
        {
          name = "Optimize SVGs";
          run = "nix run nixpkgs#svgo -- --folder assets --recursive --multipass --quiet";
        }
        {
          name = "Commit optimized images";
          uses = ghaPins.gitAutoCommit;
          "with" =
            gitAutoCommitBot
            // {
              commit_message = "Optimize images - [Skip GitHub Action]";
              file_pattern = "assets/**/*.svg";
            };
        }
      ];
    };
  };
}
