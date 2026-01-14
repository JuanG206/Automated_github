# GitHub Repository Manager (Bash)

Interactive Bash script to manage GitHub repositories using the
GitHub CLI (`gh`) and `jq`.

This project provides a menu-driven interface to automate common
GitHub repository and branch management tasks in a safe and
structured way.

## Features
- Create and delete GitHub repositories
- Clone a specific repository or all repositories
- Enforce `main` as the default branch
- Create and delete remote branches
- Merge the current branch into `main` using Pull Requests (squash)
- Protects `main` / `master` from accidental deletion
- Works with public and private repositories

## Requirements
- Linux or Unix-like system
- `bash`
- `git`
- `gh` (GitHub CLI)
- `jq`

## Installation

```bash
git clone https://github.com/your-username/github-repo-manager.git
cd github-repo-manager
chmod +x gh-menu.sh


Configuration..

Before running the script, export your GitHub username:
-> export GITHUB_USER="your-github-username"

Optional: define where repositories will be cloned:

-> export TARGET_DIR="$HOME/github-repos"

Usage

Run the script:
./gh-menu.sh

- Use the interactive menu to manage repositories and branches.


-Notes-

- You must be authenticated with GitHub CLI (gh auth login)

- SSH access to GitHub is recommended

- Some actions require running the script inside a local git repository

- This script performs destructive actions (repository/branch deletion)


- Disclaimer -

Use at your own risk!  Always verify the selected repository or branch
before confirming destructive operations.
