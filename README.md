# GitHub Orchestrator Engine

An optimized, interactive command-line interface framework to manage upstream GitHub infrastructure using the GitHub CLI (`gh`) and JSON processing layers (`jq`). 

This utility abstracts complex API calls into a single menu-driven control shell, providing secure branch synchronization pipelines and guarded repository lifecycles with immediate system logging feedback.

---

## Technical Highlights

* **Automated Upstream Handshakes:** Micro-delayed loading loops that instantly audit background SSH keys and current GitHub API authentication states.
* **Structural Branch Alignment:** Built-in hooks that intercept outdated default branch pointers (such as `master`) and transparently re-index them to `main` via remote API mutations.
* **PR Squash Merge Pipeline:** Automates workspace feature-branch synchronization by opening background Pull Requests and executing high-speed squash-merge commands cleanly.
* **Volatile Resource Protection:** Safety isolation filters built into destruction blocks to prevent accidental erasure of root targets (`main` and `master`).
* **Visual Rendering Interface:** Styled boxes utilizing specific ANSI escape color codes, large stylized ASCII title blocks, and system event log formatting.

---

## System Prerequisites

To guarantee successful execution loops and correct text visualization layouts on an Arch Linux environment, install the following package array:

```bash
sudo pacman -S git github-cli jq figlet lolcat


-Repository File Tree Architecture
Plaintext

.
├── config.ini                     # Statusbar integration module layout
├── gh-menu.sh                     # Primary core execution engine binary
└── README.md                      # Unified technical architecture manual

Installation and Deployment

    Allocate executable system bits to the central script engine footprint:
    Bash

    chmod +x gh-menu.sh

    Move the binary footprint straight into your local user execution environment or shell path configurations to use it globally.

Configuration Parameter Variables

Open gh-menu.sh with your designated code editor to adjust the core hardcoded environment strings located in the primary configuration layer:
Bash

# Target account handling queries
GITHUB_USER="JuanG206"

# Root path for mass workspace synchronization clones
TARGET_DIR="$HOME/My_github_repos/My_repos"  

Operational Execution Logs

When launching ./gh-menu.sh, the runtime environment initiates an explicit automated validation sequence:
Plaintext

[INF] Connecting to GitHub CLI...
[INF] Checking user information...
[ OK ] GitHub session connected successfully over SSH.
 * System ready. Opening main menu...
--------------------------------------------------------------------

Main Console Vectors

    Option 1 (Manage Repository Branches): Lists active remote repositories in a mapped lookup index and triggers sub-menus to generate features or drop dead paths.

    Option 2 (Provision New Upstream Repository): Queries endpoints to spawn new secure public or private spaces with automated local clones over SSH protocols.

    Option 3 & Option 4 (Catalog Cloning Engines): Downloads precise isolated structures or triggers bulk parallel downloads of your complete account software history.

    Option 5 (Decommission Upstream Repository): A guarded double-confirmation block requiring manual confirmation before sending irreversible server removal payloads.

Operational Disclaimer

This automation suite interfaces directly with destructive GitHub API actions (permanent repository unlinking and tracking head destructions). Always verify active target buffer contexts and selected index scopes prior to executing payload deployment handshakes.
