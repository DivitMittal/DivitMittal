_: {
  # Imgbot only opens pull requests and has no commit-to-default-branch mode.
  # Optimize generated SVGs in place and commit them with the same
  # auto-commit action the other asset workflows use.
  flake.actions-nix.workflows.".github/workflows/optimize-images.yml" = {
    name = "Optimize Images";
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
          uses = "actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1"; # v7.0.1
        }
        {
          name = "Install Nix";
          uses = "nixbuild/nix-quick-install-action@e0ea8f6061c766e5c1d927cea8be769a1c5108a9"; # v36
        }
        {
          name = "Optimize SVGs";
          run = "nix run nixpkgs#svgo -- --folder assets --recursive --multipass --quiet";
        }
        {
          name = "Commit optimized images";
          uses = "stefanzweifel/git-auto-commit-action@ba8f12b1ba51822476f48735ae8e6308bd9f8be6"; # v7.3.1
          "with" = {
            commit_message = "Optimize images - [Skip GitHub Action]";
            file_pattern = "assets/**/*.svg";
            commit_user_name = "github-actions";
            commit_user_email = "github-actions@users.noreply.github.com";
          };
        }
      ];
    };
  };
}
