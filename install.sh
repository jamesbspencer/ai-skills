#!/usr/bin/env bash
#
# install.sh - Installs or symlinks AI skills into agent configuration directories
#

set -euo pipefail

SCRIPT_DIR="$(CDPATH="" cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
SKILLS_DIR="${SCRIPT_DIR}/skills"

# Default configuration
DEFAULT_TARGET="${HOME}/.gemini/config/skills"
TARGET_DIR="${DEFAULT_TARGET}"
INSTALL_MODE="symlink"   # "symlink" or "copy"
FORCE=false
DRY_RUN=false
TARGET_LABEL="Antigravity / Gemini (~/.gemini/config/skills)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

show_help() {
  printf "%b" "\
${BOLD}AI Skills Installer${NC}

${BOLD}USAGE:${NC}
  ./install.sh [OPTIONS] [SKILL_NAME...]

${BOLD}DESCRIPTION:${NC}
  Symlinks (or copies) skills from this repository into your agent configuration
  directory (e.g. ~/.gemini/config/skills or ~/.agents/skills).

  If no specific skill names are given, all available skills are installed.
  Broken symlinks at destination are replaced automatically, and dangling
  symlinks pointing into this repository's skills/ directory are pruned.

${BOLD}OPTIONS:${NC}
  -g, --gemini            Install to ~/.gemini/config/skills (Default)
  -a, --agents            Install to ~/.agents/skills
  -w, --workspace [DIR]   Install locally into workspace ([DIR]/.agents/skills, default: ./.agents/skills)
      --workspace=DIR     Install into specific workspace directory
  -t, --target <DIR>      Install into a custom target directory
  -s, --symlink           Install via symbolic links (Default, auto-updates with git pull)
  -c, --copy              Install via copying files directly
  -f, --force             Overwrite existing skills/symlinks without prompting (creates backup of existing directories)
  -d, --dry-run           Show planned actions without modifying files
  -l, --list              List all available skills in this repository
  -h, --help              Show this help message

${BOLD}EXAMPLES:${NC}
  ./install.sh                              # Link all skills to ~/.gemini/config/skills
  ./install.sh code-review cpr              # Link only specific skills
  ./install.sh --agents                     # Link all skills to ~/.agents/skills
  ./install.sh --workspace                  # Link skills into current workspace (.agents/skills)
  ./install.sh --copy --force               # Copy skills instead of symlinking, overwriting existing
  ./install.sh --list                       # Show available skills
"
}

list_skills() {
  echo -e "${BOLD}Available skills in this repository:${NC}\n"
  for skill_path in "${SKILLS_DIR}"/*; do
    if [[ -d "$skill_path" && -f "${skill_path}/SKILL.md" ]]; then
      local name
      name="$(basename "$skill_path")"
      local desc
      desc=$(awk '
        BEGIN { in_desc = 0; desc_text = "" }
        /^description:[[:space:]]*>-?[[:space:]]*$/ { in_desc = 1; next }
        /^description:[[:space:]]*/ {
          sub(/^description:[[:space:]]*/, "")
          print
          exit
        }
        in_desc {
          if (/^[a-zA-Z0-9_-]+:/ || /^---$/) exit
          if (/^[[:space:]]+/) {
            sub(/^[[:space:]]+/, "")
            desc_text = (desc_text == "" ? $0 : desc_text " " $0)
          } else {
            exit
          }
        }
        END { if (desc_text != "") print desc_text }
      ' "${skill_path}/SKILL.md" | cut -c 1-85)
      printf "  ${CYAN}%-20s${NC} %s\n" "$name" "$desc"
    fi
  done
  echo ""
}

# Parse command-line options
SELECTED_SKILLS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      show_help
      exit 0
      ;;
    -l|--list)
      list_skills
      exit 0
      ;;
    -g|--gemini)
      TARGET_DIR="${HOME}/.gemini/config/skills"
      TARGET_LABEL="Antigravity / Gemini (~/.gemini/config/skills)"
      shift
      ;;
    -a|--agents)
      TARGET_DIR="${HOME}/.agents/skills"
      TARGET_LABEL="Agents (~/.agents/skills)"
      shift
      ;;
    -w=*|--workspace=*)
      local_ws="${1#*=}"
      if [[ -z "$local_ws" || "$local_ws" =~ ^- ]]; then
        echo -e "${RED}Error: --workspace= requires a valid non-empty directory path.${NC}" >&2
        exit 1
      fi
      TARGET_DIR="${local_ws}/.agents/skills"
      TARGET_LABEL="Workspace (${TARGET_DIR})"
      shift
      ;;
    -w|--workspace)
      if [[ -n "${2:-}" && ! "$2" =~ ^- && ( -d "$2" || "$2" == */* ) ]]; then
        TARGET_DIR="$2/.agents/skills"
        shift 2
      else
        TARGET_DIR="$(pwd)/.agents/skills"
        shift
      fi
      TARGET_LABEL="Workspace (${TARGET_DIR})"
      ;;
    -t=*|--target=*)
      local_target="${1#*=}"
      if [[ -z "$local_target" || "$local_target" =~ ^- ]]; then
        echo -e "${RED}Error: --target= requires a valid non-empty directory path.${NC}" >&2
        exit 1
      fi
      TARGET_DIR="$local_target"
      TARGET_LABEL="Custom (${TARGET_DIR})"
      shift
      ;;
    -t|--target)
      if [[ -z "${2:-}" || "$2" =~ ^- ]]; then
        echo -e "${RED}Error: --target requires a valid non-empty directory path.${NC}" >&2
        exit 1
      fi
      TARGET_DIR="$2"
      TARGET_LABEL="Custom (${TARGET_DIR})"
      shift 2
      ;;
    -s|--symlink)
      INSTALL_MODE="symlink"
      shift
      ;;
    -c|--copy)
      INSTALL_MODE="copy"
      shift
      ;;
    -f|--force)
      FORCE=true
      shift
      ;;
    -d|--dry-run)
      DRY_RUN=true
      shift
      ;;
    -*)
      echo -e "${RED}Unknown option: $1${NC}" >&2
      show_help
      exit 1
      ;;
    *)
      SELECTED_SKILLS+=("$1")
      shift
      ;;
  esac
done

# If no specific skills chosen, collect all skills from repository
if [[ ${#SELECTED_SKILLS[@]} -eq 0 ]]; then
  for skill_path in "${SKILLS_DIR}"/*; do
    if [[ -d "$skill_path" && -f "${skill_path}/SKILL.md" ]]; then
      SELECTED_SKILLS+=("$(basename "$skill_path")")
    fi
  done
fi

if [[ ${#SELECTED_SKILLS[@]} -eq 0 ]]; then
  echo -e "${RED}No skills found in ${SKILLS_DIR}.${NC}" >&2
  exit 1
fi

echo -e "${BOLD}=== AI Skills Installer ===${NC}"
echo -e "Target Directory: ${BLUE}${TARGET_DIR}${NC} (${TARGET_LABEL})"
echo -e "Install Mode:     ${BLUE}${INSTALL_MODE}${NC}"
if [[ "$DRY_RUN" == true ]]; then
  echo -e "Mode:             ${YELLOW}DRY-RUN (No changes will be made)${NC}"
fi
echo ""

# Ensure target directory exists
if [[ "$DRY_RUN" == false ]]; then
  mkdir -p -- "$TARGET_DIR"
fi

SUCCESS_COUNT=0
SKIP_COUNT=0
PRUNED_COUNT=0
ERROR_COUNT=0

for skill in "${SELECTED_SKILLS[@]}"; do
  # Validate skill identifier to prevent directory traversal and option injection attacks
  if [[ ! "$skill" =~ ^[a-zA-Z0-9_-]+$ ]]; then
    echo -e "❌ ${RED}Invalid skill name '${skill}': names must strictly contain alphanumeric characters, hyphens, and underscores.${NC}" >&2
    ((++ERROR_COUNT))
    continue
  fi

  SRC="${SKILLS_DIR}/${skill}"
  DEST="${TARGET_DIR}/${skill}"

  if [[ ! -d "$SRC" || ! -f "${SRC}/SKILL.md" ]]; then
    echo -e "❌ ${RED}Skill '${skill}' not found in ${SKILLS_DIR}${NC}"
    ((++ERROR_COUNT))
    continue
  fi

  # Check if destination already exists
  BACKUP=""
  NEED_REPLACE=false
  if [[ -L "$DEST" ]]; then
    CURRENT_LINK="$(readlink -- "$DEST" || true)"
    if [[ "$INSTALL_MODE" == "symlink" && "$CURRENT_LINK" == "$SRC" && "$FORCE" == false ]]; then
      echo -e "⏩ ${CYAN}${skill}${NC}: Already linked to repository (Up-to-date)"
      ((++SKIP_COUNT))
      continue
    fi

    if [[ ! -e "$DEST" ]]; then
      NEED_REPLACE=true
      if [[ "$DRY_RUN" == true ]]; then
        printf "🔧 ${YELLOW}%s${NC}: [DRY-RUN] Would replace broken symlink (currently pointing to %s)\n" "$skill" "$CURRENT_LINK"
      else
        printf "🔧 ${YELLOW}%s${NC}: Replacing broken symlink (was pointing to %s)\n" "$skill" "$CURRENT_LINK"
      fi
    elif [[ "$FORCE" == true ]]; then
      NEED_REPLACE=true
      if [[ "$DRY_RUN" == true ]]; then
        if [[ "$CURRENT_LINK" == "$SRC" && "$INSTALL_MODE" == "copy" ]]; then
          echo -e "🔄 ${YELLOW}${skill}${NC}: [DRY-RUN] Would replace existing symlink with copy"
        else
          echo -e "🔄 ${YELLOW}${skill}${NC}: [DRY-RUN] Would replace existing symlink (currently pointing to ${CURRENT_LINK})"
        fi
      elif [[ "$CURRENT_LINK" == "$SRC" && "$INSTALL_MODE" == "copy" ]]; then
        echo -e "🔄 ${YELLOW}${skill}${NC}: Replacing existing symlink with copy..."
      else
        echo -e "🔄 ${YELLOW}${skill}${NC}: Replaced existing symlink (was pointing to ${CURRENT_LINK})"
      fi
    else
      echo -e "⚠️  ${YELLOW}${skill}${NC}: Symlink already exists -> ${CURRENT_LINK} (Use --force to overwrite)"
      ((++SKIP_COUNT))
      continue
    fi
  elif [[ -d "$DEST" ]]; then
    if [[ "$FORCE" == true ]]; then
      if [[ "$DRY_RUN" == true ]]; then
        BACKUP="${DEST}.backup.$(date +%Y%m%d%H%M%S)_$$"
      else
        BACKUP="$(mktemp -d "${DEST}.backup.XXXXXXXX")"
        rmdir -- "$BACKUP"
      fi
      echo -e "📦 ${YELLOW}${skill}${NC}: Existing directory detected. Backing up to $(basename "$BACKUP")..."
      NEED_REPLACE=true
    else
      echo -e "⚠️  ${YELLOW}${skill}${NC}: Existing directory found at target. (Use --force to backup and overwrite)"
      ((++SKIP_COUNT))
      continue
    fi
  elif [[ -e "$DEST" ]]; then
    if [[ "$FORCE" == true ]]; then
      NEED_REPLACE=true
    else
      echo -e "⚠️  ${YELLOW}${skill}${NC}: File already exists at target. (Use --force to overwrite)"
      ((++SKIP_COUNT))
      continue
    fi
  fi

  # Perform installation with staging so failures never destroy an existing target
  if [[ "$DRY_RUN" == true ]]; then
    if [[ "$INSTALL_MODE" == "symlink" ]]; then
      echo -e "🔗 [DRY-RUN] Would symlink: ${DEST} -> ${SRC}"
    else
      echo -e "📋 [DRY-RUN] Would copy: ${SRC} -> ${DEST}"
    fi
    ((++SUCCESS_COUNT))
    continue
  fi

  if [[ "$INSTALL_MODE" == "symlink" ]]; then
    TMP_LINK="$(mktemp -u "${TARGET_DIR}/.${skill}.link.XXXXXXXX")"
    if ! ln -s -- "$SRC" "$TMP_LINK"; then
      echo -e "❌ ${RED}${skill}${NC}: Failed to create symlink at ${DEST}" >&2
      ((++ERROR_COUNT))
      continue
    fi
    if [[ "$NEED_REPLACE" == true ]]; then
      if [[ -n "$BACKUP" ]]; then
        mv -- "$DEST" "$BACKUP"
      else
        rm -f -- "$DEST"
      fi
    fi
    if mv -- "$TMP_LINK" "$DEST"; then
      echo -e "✅ ${GREEN}${skill}${NC}: Successfully symlinked -> ${SRC}"
      ((++SUCCESS_COUNT))
    else
      rm -f -- "$TMP_LINK"
      if [[ -n "$BACKUP" && -d "$BACKUP" && ! -e "$DEST" ]]; then
        mv -- "$BACKUP" "$DEST"
      fi
      echo -e "❌ ${RED}${skill}${NC}: Failed to create symlink at ${DEST}" >&2
      ((++ERROR_COUNT))
    fi
  else
    STAGE_DIR="$(mktemp -d "${TARGET_DIR}/.${skill}.stage.XXXXXXXX")"
    if ! cp -R -- "${SRC}/." "${STAGE_DIR}/"; then
      rm -rf -- "$STAGE_DIR"
      echo -e "❌ ${RED}${skill}${NC}: Failed to copy to ${DEST}" >&2
      ((++ERROR_COUNT))
      continue
    fi
    if ! find "$STAGE_DIR" -name "__pycache__" -type d -exec rm -rf -- {} + || \
       ! find "$STAGE_DIR" -name "*.py[cod]" -type f -exec rm -f -- {} +; then
      rm -rf -- "$STAGE_DIR"
      echo -e "❌ ${RED}${skill}${NC}: Failed to strip Python bytecode caches from ${DEST}" >&2
      ((++ERROR_COUNT))
      continue
    fi
    if [[ "$NEED_REPLACE" == true ]]; then
      if [[ -n "$BACKUP" ]]; then
        mv -- "$DEST" "$BACKUP"
      else
        rm -f -- "$DEST"
      fi
    fi
    if mv -- "$STAGE_DIR" "$DEST"; then
      echo -e "✅ ${GREEN}${skill}${NC}: Successfully copied to ${DEST}"
      ((++SUCCESS_COUNT))
    else
      rm -rf -- "$STAGE_DIR"
      if [[ -n "$BACKUP" && -d "$BACKUP" && ! -e "$DEST" ]]; then
        mv -- "$BACKUP" "$DEST"
      fi
      echo -e "❌ ${RED}${skill}${NC}: Failed to copy to ${DEST}" >&2
      ((++ERROR_COUNT))
    fi
  fi
done

# Remove dangling symlinks in target directory that point into this repository's skills/
if [[ -d "$TARGET_DIR" ]]; then
  for entry in "${TARGET_DIR}"/*; do
    [[ -L "$entry" && ! -e "$entry" ]] || continue
    link_target="$(readlink -- "$entry" || true)"
    rel_target="${link_target#"${SKILLS_DIR}/"}"
    if [[ "$link_target" == "${SKILLS_DIR}/"* && "$rel_target" =~ ^[a-zA-Z0-9_-]+/?$ ]]; then
      entry_name="$(basename -- "$entry")"
      if [[ "$DRY_RUN" == true ]]; then
        printf "🧹 [DRY-RUN] Would remove broken symlink: %s -> %s\n" "$entry_name" "$link_target"
        ((++PRUNED_COUNT))
      elif rm -f -- "$entry"; then
        printf "🧹 ${YELLOW}%s${NC}: Removed broken symlink (was pointing to %s)\n" "$entry_name" "$link_target"
        ((++PRUNED_COUNT))
      else
        printf "❌ ${RED}%s${NC}: Failed to remove broken symlink (was pointing to %s)\n" "$entry_name" "$link_target" >&2
        ((++ERROR_COUNT))
      fi
    fi
  done
fi

echo ""
echo -e "${BOLD}=== Summary ===${NC}"
echo -e "Installed / Updated: ${GREEN}${SUCCESS_COUNT}${NC}"
echo -e "Skipped:             ${CYAN}${SKIP_COUNT}${NC}"
if [[ $PRUNED_COUNT -gt 0 ]]; then
  if [[ "$DRY_RUN" == true ]]; then
    echo -e "Would Prune:         ${YELLOW}${PRUNED_COUNT}${NC}"
  else
    echo -e "Broken Links Pruned: ${YELLOW}${PRUNED_COUNT}${NC}"
  fi
fi
if [[ $ERROR_COUNT -gt 0 ]]; then
  echo -e "Errors:              ${RED}${ERROR_COUNT}${NC}"
  exit 1
fi

echo -e "\n🎉 ${BOLD}Done!${NC}"
