git_just_pull() {
    if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        echo "git_just_pull: not inside a git repository" >&2
        return 1
    fi

    local stashed=0
    local has_untracked=0

    if [[ -n "$(git ls-files --others --exclude-standard 2>/dev/null)" ]]; then
        has_untracked=1
    fi

    if ! git diff --quiet || ! git diff --cached --quiet || (( has_untracked )); then
        if ! git stash push -u -m "auto-stash before git_just_pull" >/dev/null; then
            echo "git_just_pull: failed to stash local changes" >&2
            return 1
        fi
        stashed=1
    fi

    if ! git pull --ff-only; then
        if (( stashed )); then
            echo "git_just_pull: pull failed; local changes are stashed. Use 'git stash list' and 'git stash pop' when ready." >&2
        fi
        return 1
    fi

    if (( stashed )); then
        if ! git stash pop; then
            echo "git_just_pull: pull succeeded but stash pop reported conflicts." >&2
            return 1
        fi
    fi
}

# Delete local branches whose PR is merged and whose remote branch is gone, with their worktrees. -n = dry run.
git_prune_merged() {
    if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        echo "git_prune_merged: not inside a git repository" >&2
        return 1
    fi

    local run=()
    [[ "$1" == "-n" ]] && run=(echo "would run:")

    git fetch --prune || return 1

    local here="$(git rev-parse --show-toplevel)"
    local line branch track wt pr pr_state pr_head

    for line in ${(f)"$(git for-each-ref --format='%(refname:short)|%(upstream:track)|%(worktreepath)' refs/heads)"}; do
        IFS='|' read -r branch track wt <<< "$line"
        [[ "$track" == "[gone]" ]] || continue

        pr="$(gh pr view "$branch" --json state,headRefOid --jq '"\(.state) \(.headRefOid)"' 2>/dev/null)"
        pr_state="${pr% *}"
        pr_head="${pr#* }"
        if [[ "$pr_state" != "MERGED" ]]; then
            echo "skip $branch: PR is ${pr_state:-not found}"
            continue
        fi
        # The local tip must be part of the merged PR, otherwise -D would lose commits that were never pushed.
        if ! git merge-base --is-ancestor "$branch" "$pr_head" 2>/dev/null; then
            echo "skip $branch: local commits are not in the merged PR"
            continue
        fi

        if [[ -n "$wt" ]]; then
            if [[ "$wt" == "$here" ]]; then
                echo "skip $branch: checked out here"
                continue
            fi
            if [[ -n "$(git -C "$wt" status --porcelain)" ]]; then
                echo "skip $branch: uncommitted files in $wt"
                continue
            fi
            if [[ -x "$wt/bin/teardown_worktree" ]]; then
                (cd "$wt" && $run bin/teardown_worktree) || continue
            fi
            $run git worktree remove "$wt" || continue
        fi

        $run git branch -D "$branch"
    done
}
