#!/bin/bash

# ==============================================================================
# gh-menu.sh: Interactive GitHub Repository Management Script
#
# This script requires the GitHub CLI ('gh') and JQ ('jq') to be installed.
# It uses the authenticated GitHub user session. No sensitive data, hardcoded 
# users, or absolute paths are included, making it highly portable.
#
# INSTRUCTIONS FOR USERS:
# 1. Install 'gh' and 'jq'.
# 2. Run 'gh auth login' to authenticate the CLI.
# 3. If using the Delete Repository option, run: 
#    'gh auth refresh -h github.com -s delete_repo'
# ==============================================================================

# --- DYNAMIC CONFIGURATION AND VERIFICATION ---

# Check for required tools
if ! command -v gh &> /dev/null || ! command -v jq &> /dev/null; then
    echo "ERROR: 'github-cli (gh)' and 'jq' are required to run this script."
    exit 1
fi

# Dynamically get the authenticated GitHub user
GITHUB_USER=$(gh api user -q '.login' 2>/dev/null)

if [[ -z "$GITHUB_USER" ]]; then
    echo "ERROR: Could not retrieve GitHub user. Please ensure the CLI is authenticated."
    echo "Run 'gh auth login' to authenticate the GitHub CLI."
    exit 1
fi

# Default directory suggestion for mass clone operation (for user guidance only)
DEFAULT_CLONE_DIR="$HOME/My_github_repos" 
# ---------------------------------------------

# --- AUXILIARY FUNCTIONS ---

# Function to list and select a repository (used by Option 1)
select_repository() {
    
    local RAW_GH_JSON
    RAW_GH_JSON=$(gh repo list "$GITHUB_USER" --limit 1000 --json name 2>/dev/null)
    local GH_EXIT_CODE=$?
    
    if [ $GH_EXIT_CODE -ne 0 ]; then
        echo "CRITICAL GH ERROR: The gh command failed (Code $GH_EXIT_CODE). Check your authentication." >&2
        return 1
    fi

    local REPOS
    REPOS=$(echo "$RAW_GH_JSON" | jq -r '.[].name')

    if [[ -z "$REPOS" ]]; then
        echo "WARNING: The repository list is EMPTY." >&2
        return 1
    fi

    echo "" >&2
    echo "===================================" >&2
    echo "--- Repositories for $GITHUB_USER ---" >&2
    echo "===================================" >&2
    local i=1
    local REPO_NAMES=()
    for name in $REPOS; do
        name=$(echo "$name" | xargs)
        if [[ -n "$name" ]]; then
            echo "$i) $name" >&2  
            REPO_NAMES+=("$name")
            i=$((i+1))
        fi
    done
    echo "===================================" >&2
    
    local CHOICE_INPUT
    read -p "Enter the number or the EXACT name of the repository to manage: " CHOICE_INPUT >&2 
    
    local REPO_NAME=""
    if [[ -z "$CHOICE_INPUT" ]]; then
        return 1
    elif [[ "$CHOICE_INPUT" =~ ^[0-9]+$ ]]; then
        if [ "$CHOICE_INPUT" -ge 1 ] && [ "$CHOICE_INPUT" -lt "$i" ]; then
            REPO_NAME="${REPO_NAMES[$CHOICE_INPUT-1]}"
        else
            echo "ERROR: Number out of range." >&2
            return 1
        fi
    else
        REPO_NAME="$CHOICE_INPUT"
    fi

    if [[ -z "$REPO_NAME" ]]; then
        return 1 
    fi
    
    echo "$REPO_NAME"
}

# Function to list only repository names (used by Option 3 and 5)
list_repo_names() {
    local RAW_GH_JSON
    RAW_GH_JSON=$(gh repo list "$GITHUB_USER" --limit 1000 --json name 2>/dev/null)
    local GH_EXIT_CODE=$?
    
    if [ $GH_EXIT_CODE -ne 0 ]; then
        echo "CRITICAL GH ERROR: The gh command failed (Code $GH_EXIT_CODE). Check your authentication." >&2
        return 1
    fi

    local REPOS
    REPOS=$(echo "$RAW_GH_JSON" | jq -r '.[].name')

    if [[ -z "$REPOS" ]]; then
        echo "WARNING: The repository list is EMPTY." >&2
        return 1
    fi

    echo ""
    echo "--- Available Repositories for $GITHUB_USER ---"
    echo "$REPOS"
    echo "------------------------------------------------"
}

# --- BRANCH MANAGEMENT FUNCTIONS ---

# Function to ensure the default branch is 'main'
set_main_branch() {
    local REPO_NAME="$1"
    local CURRENT_DEFAULT=""
    
    echo "" 
    echo "--- INITIALIZING REPO: $REPO_NAME ---"
    echo "" 

    CURRENT_DEFAULT=$(gh repo view "$GITHUB_USER/$REPO_NAME" --json defaultBranchRef --jq '.defaultBranchRef.name' 2>/dev/null)

    if [[ -z "$CURRENT_DEFAULT" ]]; then
        if gh repo view "$GITHUB_USER/$REPO_NAME" --json isArchived --jq '.isArchived' 2>/dev/null; then
            echo "WARNING: Repository '$REPO_NAME' is EMPTY or connection failed."
            echo "REQUIRED ACTION: Make the first 'commit' on 'main' locally for the menu to work."
            echo "----------------------------------------------------------------"
            return 0
        fi
        echo "ERROR: Could not determine the default branch for $REPO_NAME."
        return 1
    fi
    echo "Current default branch: $CURRENT_DEFAULT"


    if [[ "$CURRENT_DEFAULT" == "master" ]]; then
        echo "WARNING: Default branch is 'master'. Renaming to 'main'..."
        
        gh api repos/"$GITHUB_USER"/"$REPO_NAME"/branches/master/rename \
            -f new_name='main' > /dev/null 2>/dev/null
        
        if [ $? -eq 0 ]; then
            echo "SUCCESS: Branch 'master' renamed to 'main'."
            CURRENT_DEFAULT="main"
        else
            echo "CRITICAL ERROR renaming 'master' to 'main'. Stopping."
            return 1
        fi
    fi
    
    echo "" 
    return 0
}

# Function to create a new branch (with local sync option)
create_branch() {
    local REPO_NAME="$1"
    local BASE_SHA BASE_BRANCH NEW_BRANCH

    echo "--- Creating new branch in $REPO_NAME ---"

    BASE_SHA=$(gh api repos/"$GITHUB_USER"/"$REPO_NAME"/branches/main -q '.commit.sha' 2>/dev/null)
    BASE_BRANCH="main"

    if [[ -z "$BASE_SHA" ]]; then
        BASE_SHA=$(gh api repos/"$GITHUB_USER"/"$REPO_NAME"/branches/master -q '.commit.sha' 2>/dev/null)
        BASE_BRANCH="master"
    fi

    if [[ -z "$BASE_SHA" ]]; then
        echo "----------------------------------------------------------------"
        echo "CRITICAL ERROR: Could not find the SHA of the base branch ('main'/'master')."
        echo "REQUIRED ACTION: Repository '$REPO_NAME' is EMPTY."
        echo "To create a branch, you must first make the FIRST 'commit' on 'main'."
        echo "----------------------------------------------------------------"
        return 1
    fi
    
    echo "Base branch detected: $BASE_BRANCH"

    read -p "New branch name: " NEW_BRANCH
    
    NEW_BRANCH=$(echo "$NEW_BRANCH" | tr -d '[:cntrl:]') 
    
    if [[ -z "$NEW_BRANCH" ]]; then
        echo "Branch creation cancelled."
        return
    fi
    
    gh api repos/"$GITHUB_USER"/"$REPO_NAME"/git/refs \
        -f ref="refs/heads/$NEW_BRANCH" \
        -f sha="$BASE_SHA" > /dev/null 2>/dev/null

    if [ $? -eq 0 ]; then
        echo "SUCCESS: Branch '$NEW_BRANCH' created successfully on GitHub."
        
        read -p "Do you want to sync and checkout to the local branch '$NEW_BRANCH' now? (y/N): " SYNC_CONFIRM
        
        if [[ "$SYNC_CONFIRM" =~ ^[Yy]$ ]]; then
            echo "Syncing..."
            git fetch origin > /dev/null 2>&1 
            
            git checkout "$NEW_BRANCH" 2>/dev/null
            
            if [ $? -eq 0 ]; then
                echo "SUCCESS: You are now on the local branch '$NEW_BRANCH'."
            else
                echo "WARNING: Could not checkout to the local branch. Run 'git checkout $NEW_BRANCH' manually."
            fi
        fi

    else
        echo "ERROR: Failed to create the branch. Check GH CLI output above."
    fi
    echo "" 
}

# Function to delete a branch
delete_branch() {
    local REPO_NAME="$1"
    
    echo "--- Available branches for deletion (excluding main/master) ---"

    local BRANCHES=$(gh api repos/"$GITHUB_USER"/"$REPO_NAME"/branches --jq '.[].name' 2>/dev/null | grep -vE '^(main|master)$')

    if [[ -z "$BRANCHES" ]]; then
        echo "WARNING: No branches found to delete."
        echo "" 
        return
    fi

    local i=1
    local DELETE_OPTIONS=()
    for name in $BRANCHES; do
        echo "$i) $name"
        DELETE_OPTIONS+=("$name")
        i=$((i+1))
    done
    echo "------------------------------------------------------------------------"

    local DELETE_INPUT
    read -p "Enter the number or the EXACT name of the branch to DELETE: " DELETE_INPUT

    if [[ -z "$DELETE_INPUT" ]]; then
        echo "Deletion cancelled."
        echo ""
        return
    fi

    local BRANCH_TO_DELETE=""

    if [[ "$DELETE_INPUT" =~ ^[0-9]+$ ]]; then
        if [ "$DELETE_INPUT" -ge 1 ] && [ "$DELETE_INPUT" -lt "$i" ]; then
            BRANCH_TO_DELETE="${DELETE_OPTIONS[$DELETE_INPUT-1]}"
        else
            echo "ERROR: Number out of range."
            echo ""
            return 1
        fi
    else
        BRANCH_TO_DELETE="$DELETE_INPUT"
    fi
    
    read -p "CAUTION! Are you sure you want to DELETE '$BRANCH_TO_DELETE' from $REPO_NAME? (y/N): " CONFIRM
    
    if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
        
        local API_OUTPUT
        API_OUTPUT=$(gh api repos/"$GITHUB_USER"/"$REPO_NAME"/git/refs/heads/"$BRANCH_TO_DELETE" -X DELETE 2>&1)
        local EXIT_CODE=$?
        
        if [ $EXIT_CODE -eq 0 ]; then
            echo "SUCCESS: Branch '$BRANCH_TO_DELETE' deleted."
        else
            echo "----------------------------------------------------------------"
            echo "CRITICAL GH CLI ERROR deleting '$BRANCH_TO_DELETE'."
            echo "API RESPONSE: $API_OUTPUT"
            echo "----------------------------------------------------------------"
        fi
    else
        echo "Deletion cancelled by user."
    fi
    echo "" 
}

# Function to merge the current branch to 'main'
merge_to_main() {
    local REPO_NAME="$1"
    
    if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        echo "ERROR: You must run this script INSIDE the local repository ($REPO_NAME) to merge branches."
        echo ""
        return 1
    fi
    
    local CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)

    if [[ "$CURRENT_BRANCH" == "main" || "$CURRENT_BRANCH" == "master" ]]; then
        echo "ERROR: Cannot merge 'main' into itself. Please switch to the branch you wish to merge."
        echo ""
        return 1
    fi
    
    echo "--- Merging '$CURRENT_BRANCH' into 'main' on GitHub ($REPO_NAME) ---"
    
    read -p "Are you sure you want to create and merge a Pull Request from '$CURRENT_BRANCH' to 'main'? (y/N): " CONFIRM
    
    if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
        
        echo "Creating Pull Request and merging with 'squash' strategy..."
        
        git push origin "$CURRENT_BRANCH" 2>/dev/null
        
        gh pr create --title "Merge $CURRENT_BRANCH to main (via gh-menu)" --body "Automatic merge from gh-menu script." --base main --head "$CURRENT_BRANCH" --fill > /dev/null 2>&1
        
        local PR_ID=$(gh pr list --state open --head "$CURRENT_BRANCH" --json number -q '.[0].number')
        
        if [[ -n "$PR_ID" ]]; then
            local MERGE_OUTPUT=$(gh pr merge "$PR_ID" --squash --delete-branch 2>&1)
            local EXIT_CODE=$?
            
            if [ $EXIT_CODE -eq 0 ]; then
                echo "SUCCESS: Branch '$CURRENT_BRANCH' has been squashed-merged to 'main' and deleted remotely."
                git checkout main 2>/dev/null
                git branch -D "$CURRENT_BRANCH" 2>/dev/null
                echo "WARNING: Local branch '$CURRENT_BRANCH' was deleted, and you switched to 'main'."
            else
                echo "----------------------------------------------------------------"
                echo "ERROR: Pull Request merge failed (code $EXIT_CODE). There may be conflicts."
                echo "GH CLI OUTPUT: $MERGE_OUTPUT"
                echo "----------------------------------------------------------------"
            fi
        else
            echo "WARNING: PR creation failed, or the branch was already merged/up-to-date."
        fi
    else
        echo "Merge cancelled."
    fi
    echo ""
}

# --- MAIN MENU FUNCTIONS ---

# Function to create a new repository
create_new_repo() {
    read -p "New repository name: " REPO_NAME
    if [[ -z "$REPO_NAME" ]]; then return; fi 

    read -p "Description (optional): " DESCRIPTION
    
    echo "Visibility:"
    echo "1) Public"
    echo "2) Private"
    read -p "Select (1 or 2): " VISIBILITY_CHOICE

    if [[ "$VISIBILITY_CHOICE" == "1" ]]; then VISIBILITY_FLAG="--public"; else VISIBILITY_FLAG="--private"; fi

    echo "Creating repository '$REPO_NAME'..."
    gh repo create "$REPO_NAME" $VISIBILITY_FLAG --description "$DESCRIPTION" --add-readme 2>/dev/null

    if [ $? -eq 0 ]; then
        echo "SUCCESS: Repository '$REPO_NAME' created and configured on GitHub."
        
        set_main_branch "$REPO_NAME"
        
        read -p "Do you want to clone '$REPO_NAME' into the current directory ($(pwd)) now? (y/N): " CLONE_CONFIRM
        if [[ "$CLONE_CONFIRM" =~ ^[Yy]$ ]]; then
            git clone git@github.com:"$GITHUB_USER"/"$REPO_NAME".git 2>/dev/null
            if [ $? -eq 0 ]; then
                echo "SUCCESS: Repository cloned successfully."
            else
                echo "ERROR: Cloning failed."
            fi
        fi
    else
        echo "ERROR: Failed to create repository. Check GH CLI output above."
    fi
}

# Function to clone a specific repository (Clones into $PWD)
clone_specific_repo() {
    list_repo_names
    
    read -p "Enter the EXACT name of the repository to CLONE: " REPO_NAME
    if [[ -z "$REPO_NAME" ]]; then echo "Cloning cancelled."; return; fi
    
    local REPO_URL="git@github.com:$GITHUB_USER/$REPO_NAME.git"
    
    echo "Cloning $REPO_NAME into the current directory ($(pwd))..."
    
    git clone "$REPO_URL" 2>/dev/null
    
    if [ $? -eq 0 ]; then
        echo "SUCCESS: Repository '$REPO_NAME' cloned successfully."
    else
        echo "ERROR: Cloning failed. Check if the name is correct or if you have SSH permissions."
    fi
    echo ""
}

# Function to clone ALL repositories (Asks for target directory)
clone_all_repos_robust() {
    local TARGET_DIR_CLONE
    
    read -p "Enter the ABSOLUTE path where to clone ALL repositories (e.g., $DEFAULT_CLONE_DIR): " TARGET_DIR_CLONE
    
    if [[ -z "$TARGET_DIR_CLONE" ]]; then 
        echo "Path not provided. Mass cloning cancelled."
        return
    fi
    
    echo "Cloning ALL repositories (public and private) from $GITHUB_USER into $TARGET_DIR_CLONE..."
    
    mkdir -p "$TARGET_DIR_CLONE"
    cd "$TARGET_DIR_CLONE" || { echo "ERROR: Could not access directory $TARGET_DIR_CLONE"; return 1; }

    local RAW_GH_JSON
    RAW_GH_JSON=$(gh repo list "$GITHUB_USER" --limit 1000 --json sshUrl 2>&1)
    
    if [ $? -ne 0 ]; then
        echo "ERROR: Failed to get repository list. Check SSH authentication."
        echo "GH CLI OUTPUT: $RAW_GH_JSON"
        return 1
    fi

    local REPOS
    REPOS=$(echo "$RAW_GH_JSON" | jq -r '.[].sshUrl')

    if [[ -z "$REPOS" ]]; then
        echo "WARNING: No repository URLs found."
        return 1
    fi

    echo "$REPOS" | while read repo_url; do
        repo_url=$(echo "$repo_url" | xargs) 
        
        if [[ -n "$repo_url" ]]; then
            echo "Cloning: $repo_url"
            git clone "$repo_url" 2>/dev/null
        fi
    done

    echo "ALL repository cloning complete!"
}

# Function to delete a GitHub repository
delete_repository() {
    list_repo_names
    
    read -p "Enter the EXACT name of the repository to DELETE (CAUTION!): " REPO_NAME
    if [[ -z "$REPO_NAME" ]]; then echo "Deletion cancelled."; return; fi
    
    read -p "CRITICAL WARNING! This will PERMANENTLY DELETE '$REPO_NAME' from GitHub. Are you SURE? (Type 'YES' in uppercase to confirm): " CONFIRM

    if [[ "$CONFIRM" == "YES" ]]; then
        echo "Deleting repository $REPO_NAME..."
        
        gh repo delete "$GITHUB_USER/$REPO_NAME" --yes
        
        if [ $? -eq 0 ]; then
            echo "SUCCESS: Repository '$REPO_NAME' PERMANENTLY DELETED from GitHub."
            
            if [ -d "$REPO_NAME" ]; then
                read -p "Do you also want to delete the local folder '$REPO_NAME' from ($(pwd))? (y/N): " DELETE_LOCAL_CONFIRM
                if [[ "$DELETE_LOCAL_CONFIRM" =~ ^[Yy]$ ]]; then
                    rm -rf "$REPO_NAME"
                    echo "WARNING: Local folder '$REPO_NAME' was deleted."
                fi
            fi
        else
            echo "ERROR: Deletion failed. Check if the name is correct or if you have the 'delete_repo' permission (gh auth refresh -h github.com -s delete_repo)."
        fi
    else
        echo "Repository deletion cancelled."
    fi
    echo ""
}


# --- REPOSITORY ACTION SUBMENU ---
repo_action_menu() {
    local REPO="$1"
    
    echo "Syncing remote branches..."
    git fetch origin > /dev/null 2>/dev/null 
    echo "" 

    while true; do
        echo "--- Actions for Repository $REPO ---"
        echo "1) Create New Branch"
        echo "2) Delete Remote Branch"
        echo "3) Merge Current Branch to 'main' (with PR and Squash)"
        echo "4) Back to Main Menu"
        echo "----------------------------------------"

        local action_num
        read -p "Select an option (1-4): " action_num

        case "$action_num" in
            1) create_branch "$REPO";;
            2) delete_branch "$REPO";;
            3) merge_to_main "$REPO";;
            4) break;;
            *) echo "Invalid option.";;
        esac
    done
}

# --- MAIN MENU ---
main_menu() {
    while true; do
        echo ""
        echo "============================="
        echo "    GIT MAIN MENU    "
        echo "============================="
        echo "1) Manage Repositories (Ensure 'main')"
        echo "2) Create New Repository"
        echo "3) Clone Specific Repository (Clones to PWD)"
        echo "4) Clone ALL Repositories (Prompts for path)"
        echo "5) Delete a GitHub Repository"
        echo "6) Exit"
        echo "-----------------------------"

        local choice_num
        read -p "Select an option (1-6): " choice_num

        case "$choice_num" in
            1)
                local REPO=$(select_repository) 
                
                if [ -n "$REPO" ]; then
                    if set_main_branch "$REPO"; then 
                        repo_action_menu "$REPO"
                    fi
                fi
                ;;
            2)
                create_new_repo
                ;;
            3)
                clone_specific_repo
                ;;
            4)
                clone_all_repos_robust 
                ;;
            5)
                delete_repository
                ;;
            6)
                echo "Exiting script. Thank you!"
                exit 0
                ;;
            *)
                echo "Invalid option: $choice_num. Please try again."
                ;;
        esac
    done
}

# Start the script
main_menu
