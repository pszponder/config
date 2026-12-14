#!/usr/bin/env bash

# Claude Code sends one JSON object on stdin. Read its fields in one jq pass
# and replace control characters so each value occupies a single output line.
fields=$(jq -r '
  def percent: if type == "number" then round else "" end;
  [
    (.model.display_name // "?"),
    (.effort.level // ""),
    (.workspace.current_dir // .cwd // ""),
    (.session_id // ""),
    (.context_window.used_percentage | percent),
    (.rate_limits.five_hour.used_percentage | percent),
    (.rate_limits.seven_day.used_percentage | percent)
  ][] | tostring | gsub("[\u0000-\u001f\u007f]"; " ")
') || exit 1

{
    IFS= read -r model
    IFS= read -r effort
    IFS= read -r cwd
    IFS= read -r session_id
    IFS= read -r context
    IFS= read -r five_hour
    IFS= read -r seven_day
} <<< "$fields"

# Show the short commit ID when HEAD is detached. Outside Git, omit the segment.
branch=""
if [[ -n "$cwd" ]]; then
    branch=$(git --no-optional-locks -C "$cwd" symbolic-ref --short HEAD 2>/dev/null ||
        git --no-optional-locks -C "$cwd" rev-parse --short HEAD 2>/dev/null)
fi

cyan=$'\033[36m'
green=$'\033[32m'
yellow=$'\033[33m'
red=$'\033[31m'
blue=$'\033[34m'
magenta=$'\033[35m'
dim=$'\033[2m'
reset=$'\033[0m'
separator=" ${dim}|${reset} "

# First row: model, optional effort and Git ref, and the current directory.
line1="${cyan}${model}${reset}"
[[ -n "$effort" ]] && line1+="${separator}${yellow}effort: ${effort}${reset}"
[[ -n "$branch" ]] && line1+="${separator}${green}${branch}${reset}"
[[ -n "$cwd" ]] && line1+="${separator}${blue}${cwd}${reset}"

# Each of the 20 segments represents 5 percentage points.
segment_count=20
filled=0
if [[ -n "$context" ]]; then
    filled=$((context / 5))
fi
bar=""
for ((i = 0; i < segment_count; i++)); do
    if ((i < filled)); then
        bar+="█"
    else
        bar+="░"
    fi
done

# Keep the empty bar visible while context usage is unavailable.
line2="ctx ${bar} --%"
if [[ -n "$context" ]]; then
    # Green below 30%, yellow at 30–39%, and red from 40%.
    color="$green"
    if ((context >= 40)); then
        color="$red"
    elif ((context >= 30)); then
        color="$yellow"
    fi
    line2="${color}ctx ${bar} ${context}%${reset}"
fi
# Claude Code may omit rate limits or the session ID from its input.
[[ -n "$five_hour" ]] && line2+="${separator}5h: ${five_hour}%"
[[ -n "$seven_day" ]] && line2+="${separator}7d: ${seven_day}%"
[[ -n "$session_id" ]] && line2+="${separator}${magenta}${session_id}${reset}"

printf '%s\n%s\n' "$line1" "$line2"
