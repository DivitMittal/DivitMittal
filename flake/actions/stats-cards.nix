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

  # github-stats-extended hard-caps pin descriptions at 3 lines, so
  # description_lines_count=4 is silently clamped to 3. Static <tspan> wrapping
  # uses Segoe UI metrics, which clips horizontally on macOS/Linux fallback
  # fonts. Browser wrapping at the native 400px width keeps the 13px font at
  # 1:1 scale in GitHub's two-column table (wider cards get downscaled and
  # become hard to read); a follow-up step expands card height for a 4th line.
  pinOptions = repo:
    lib.concatStringsSep "&" [
      "username=\${{ github.repository_owner }}"
      "repo=${repo}"
      "title_color=58A6FF"
      "text_color=8B949E"
      "icon_color=79C0FF"
      "bg_color=0D1117"
      "border_color=30363D"
      "border_radius=4"
      "hide_border=false"
      "show_owner=false"
      "show_icons=true"
      "card_width=400"
      "browser_rendering=true"
      "description_lines_count=3"
    ];

  pinStep = repo: {
    name = "Generate pin: ${repo}";
    uses = "stats-organization/github-readme-stats-action@v2";
    "with" = {
      card = "pin";
      options = pinOptions repo;
      path = "assets/pins/pin-${repo}.svg";
      token = "\${{ secrets.PROFILE_README_TOKEN }}";
    };
  };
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
              options = "username=\${{ github.repository_owner }}&langs_count=14&theme=transparent&hide_progress=true&show_icons=true&hide_border=true";
              path = "assets/top-langs.svg";
              token = "\${{ secrets.PROFILE_README_TOKEN }}";
            };
          }
        ]
        # Pinned-repo cards. Each step renders a single repo's stats card
        # (forks omitted — these showcase original work only).
        ++ map pinStep pinnedRepos
        ++ [
          {
            name = "Expand pin descriptions to four lines";
            run = "node scripts/expand-pin-descriptions.mjs";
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
