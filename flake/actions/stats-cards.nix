{
  lib,
  ghaPins,
  ...
}: let
  pinnedRepos = [
    "infra-nixCfg"
    "ai-nixCfg"
    "TLTR"
    "CARLA-Autonomous-Driving"
    "firefox-nixCfg"
    "forge-tofu"
    "awesome"
    "Driver-Drowsiness-Detection"
  ];
in {
  flake.actions-nix.workflows.".github/workflows/stats-cards.yml" = {
    name = "Stats Cards";
    on = {
      schedule = [{cron = "30 * * * *";}]; # hourly, offset 30m from metrics
      push.branches = ["master"];
      pull_request.branches = ["master"];
      workflow_dispatch = {};
    };
    jobs.stats-cards-job = {
      name = "Generates stats cards";
      environment.name = "profile-readme";
      permissions.contents = "write";
      steps =
        [
          {
            name = "Checkout repo";
            uses = ghaPins.checkout;
          }
          {
            name = "Generate top languages card";
            # `stats-organization/github-readme-stats-action@v2` is the
            # maintained successor to `readme-tools/github-readme-stats-action`
            # (which depended on the now-deprecated
            # `anuraghazra/github-readme-stats`). It renders cards via
            # `stats-organization/github-stats-extended`. The query-string
            # options format is preserved, so the options below are unchanged.
            uses = "stats-organization/github-readme-stats-action@v2";
            "with" = {
              card = "top-langs";
              options = "username=\${{ github.repository_owner }}&langs_count=14&theme=transparent&hide_progress=true&show_icons=true&hide_border=true&card_width=290";
              path = "assets/top-langs.svg";
              token = "\${{ secrets.PROFILE_README_TOKEN }}";
            };
          }
        ]
        ++ [
          {
            # Pinned-repo cards mirror GitHub's native pinned cards (16px
            # padding, 14px/600 title, 12px/18px text, Mona Sans) at a 292px
            # intrinsic width for phones and 396px (`-wide`) for desktop, so
            # the README table shows them at 1:1 scale with full,
            # browser-wrapped descriptions.
            name = "Generate pinned repo cards";
            run = "node scripts/render-pins.mjs \${{ github.repository_owner }} ${lib.concatStringsSep " " pinnedRepos}";
            env.GITHUB_TOKEN = "\${{ secrets.PROFILE_README_TOKEN }}";
          }
          {
            name = "Commit stats cards";
            uses = ghaPins.gitAutoCommit;
            "with" = {
              commit_message = "Update stats cards - [Skip GitHub Action]";
              file_pattern = "assets/*.svg assets/pins/*.svg";
              commit_user_name = "github-actions";
              commit_user_email = "github-actions@users.noreply.github.com";
            };
          }
        ];
    };
  };
}
