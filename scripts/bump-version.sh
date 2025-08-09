#!/bin/bash

# Universal Android Version Bumping Script
# Works with any Android project structure

set -e

# Load project configuration
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SCRIPT_DIR/version-config.sh" 2>/dev/null || true

# Defaults if config not found
MODULE_NAME=${MODULE_NAME:-app}
BUILD_FILE=${BUILD_FILE:-$MODULE_NAME/build.gradle}
FLAVORS=${FLAVORS:-production staging dev}

TYPE=${1:-patch}

echo "📱 Version Bump"
echo "==============="

# Detect build file type
if [[ $BUILD_FILE == *.kts ]]; then
    IS_KTS=true
else
    IS_KTS=false
fi

# Find current version
if [ ! -f "$BUILD_FILE" ]; then
    echo "❌ Build file not found: $BUILD_FILE"
    exit 1
fi

# Extract version (works for both .gradle and .gradle.kts)
CURRENT_VERSION=$(grep -E "versionName\s*(=|:)?\s*[\"']" "$BUILD_FILE" | head -1 | sed -E "s/.*versionName\s*(=|:)?\s*[\"']([^\"']+)[\"'].*/\2/")
CURRENT_CODE=$(grep -E "versionCode\s*(=|:)?\s*" "$BUILD_FILE" | head -1 | sed -E "s/.*versionCode\s*(=|:)?\s*([0-9]+).*/\2/")

if [ -z "$CURRENT_VERSION" ]; then
    echo "❌ Could not find current version"
    exit 1
fi

echo "Current: $CURRENT_VERSION (code: $CURRENT_CODE)"

# Parse version
IFS='.' read -ra VERSION_PARTS <<< "$CURRENT_VERSION"
MAJOR=${VERSION_PARTS[0]:-0}
MINOR=${VERSION_PARTS[1]:-0}
PATCH=${VERSION_PARTS[2]:-0}

# Bump based on type
case $TYPE in
    major)
        MAJOR=$((MAJOR + 1))
        MINOR=0
        PATCH=0
        ;;
    minor)
        MINOR=$((MINOR + 1))
        PATCH=0
        ;;
    patch)
        PATCH=$((PATCH + 1))
        ;;
    *)
        echo "❌ Invalid type. Use: major, minor, or patch"
        exit 1
        ;;
esac

NEW_VERSION="$MAJOR.$MINOR.$PATCH"
NEW_CODE=$((CURRENT_CODE + 1))

echo "New: $NEW_VERSION (code: $NEW_CODE)"

# Update build file
if [ "$IS_KTS" = true ]; then
    # Kotlin DSL
    sed -i.bak -E "s/versionName\s*=\s*\"[^\"]+\"/versionName = \"$NEW_VERSION\"/" "$BUILD_FILE"
    sed -i.bak -E "s/versionCode\s*=\s*[0-9]+/versionCode = $NEW_CODE/" "$BUILD_FILE"
else
    # Groovy DSL - Update for each flavor if they exist
    if grep -q "productFlavors" "$BUILD_FILE"; then
        for FLAVOR in $FLAVORS; do
            if grep -q "$FLAVOR {" "$BUILD_FILE"; then
                # Update within flavor block
                sed -i.bak "/$FLAVOR {/,/^    }/ s/versionName '[^']*'/versionName '$NEW_VERSION'/" "$BUILD_FILE"
                sed -i.bak "/$FLAVOR {/,/^    }/ s/versionCode [0-9]*/versionCode $NEW_CODE/" "$BUILD_FILE"
            fi
        done
    else
        # Update in defaultConfig
        sed -i.bak "/defaultConfig {/,/^    }/ s/versionName [\"'][^\"']*[\"']/versionName \"$NEW_VERSION\"/" "$BUILD_FILE"
        sed -i.bak "/defaultConfig {/,/^    }/ s/versionCode [0-9]*/versionCode $NEW_CODE/" "$BUILD_FILE"
    fi
fi

# Clean backup
rm -f "${BUILD_FILE}.bak"

echo "✅ Version bumped to $NEW_VERSION"

# Update CHANGELOG if it exists
if [ -f "CHANGELOG.md" ]; then
    # Add new version section
    TEMP_FILE=$(mktemp)
    {
        echo "## [$NEW_VERSION] - $(date +%Y-%m-%d)"
        echo ""
        echo "### Added"
        echo ""
        echo "### Changed"
        echo ""
        echo "### Fixed"
        echo ""
        echo ""
    } > "$TEMP_FILE"
    
    # Insert after header
    sed -i.bak '/^## \[/,$d' CHANGELOG.md
    cat "$TEMP_FILE" >> CHANGELOG.md
    sed -n '/^## \[/,$p' CHANGELOG.md.bak >> CHANGELOG.md
    rm CHANGELOG.md.bak "$TEMP_FILE"
    
    echo "📝 CHANGELOG.md updated"
fi

# Offer to commit
read -p "Create git commit? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    git add "$BUILD_FILE"
    [ -f "CHANGELOG.md" ] && git add CHANGELOG.md
    
    git commit -m "chore: bump version to $NEW_VERSION

Version: $NEW_VERSION
Build: $NEW_CODE
Type: $TYPE"
    
    echo "✅ Committed version bump"
fi

echo ""
echo "Next steps:"
echo "1. Update CHANGELOG.md with changes"
echo "2. Push to trigger CI/CD"
echo "3. Create release tag if needed"