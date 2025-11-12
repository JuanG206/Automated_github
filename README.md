# Automated_github
Script that automate github funtions trough the terminal

# 🧑‍💻 gh-menu: Interactive Repository Management Menu using GitHub CLI

This is a robust and highly portable Bash script designed to simplify common Git and GitHub tasks through a command-line menu. It leverages the power of the **GitHub CLI (`gh`)** and `jq` to manage repositories, create/delete branches, perform merges (using squash), and handle cloning operations interactively.

**Note:** This script is entirely portable and contains no hardcoded paths, user credentials, or sensitive information. It automatically authenticates using the user's existing `gh CLI` session.

## 🚀 Prerequisites

To use this script, you must have the following tools installed on your system:

1.  **Git:** The version control system.
2.  **GitHub CLI (`gh`):** The official GitHub command-line interface.
3.  **jq:** A lightweight and flexible command-line JSON processor.

### Required Authentication

Before running the script, you must be logged in to the GitHub CLI and have granted the necessary permissions.

1.  **Log in (if you haven't already):**
    ```bash
    gh auth login
    ```
2.  **Add Delete Permission (If you plan to use Option 5):**
    ```bash
    gh auth refresh -h github.com -s delete_repo
    ```

## 📋 Usage Instructions

### 1. Save the Script

Save the Bash script content provided below into a file named `gh-menu.sh` (or just `gh-menu`).

### 2. Grant Execute Permissions

Make the script executable:

```bash
chmod +x gh-menu.sh
