#!/bin/bash

# Android CI/CD Template Setup Script
# This script integrates the CI/CD template into your Android project

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(pwd)"

echo "🚀 Android CI/CD Template Setup"
echo "==============================="
echo ""

# Check if we're in an Android project
if [ ! -f "settings.gradle" ] && [ ! -f "settings.gradle.kts" ]; then
    echo "❌ Error: This doesn't appear to be an Android project root."
    echo "   Please run this script from your project root directory."
    exit 1
fi

# Get project information
echo "📱 Detecting project configuration..."

# Try to detect app module name
if [ -d "app" ]; then
    APP_MODULE="app"
elif [ -d "mobile" ]; then
    APP_MODULE="mobile"
else
    read -p "Enter your app module name: " APP_MODULE
fi

# Try to detect package name
MANIFEST_PATH="$APP_MODULE/src/main/AndroidManifest.xml"
if [ -f "$MANIFEST_PATH" ]; then
    PACKAGE_NAME=$(grep -o 'package="[^"]*"' "$MANIFEST_PATH" | cut -d'"' -f2 | head -1)
    echo "Detected package: $PACKAGE_NAME"
else
    read -p "Enter your package name (e.g., com.example.app): " PACKAGE_NAME
fi

# Get app name
read -p "Enter your app name: " APP_NAME

# Check for existing CI/CD setup
if [ -d ".github/workflows" ]; then
    echo "⚠️  Warning: .github/workflows already exists"
    read -p "Do you want to backup existing workflows? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        mv .github/workflows .github/workflows.backup.$(date +%Y%m%d%H%M%S)
        echo "✅ Existing workflows backed up"
    fi
fi

echo ""
echo "📁 Creating directory structure..."

# Create directories
mkdir -p .github/workflows
mkdir -p .cicd/templates
mkdir -p fastlane/metadata/android/en-US/changelogs
mkdir -p scripts/hooks
mkdir -p signing

echo "✅ Directories created"

echo ""
echo "📄 Copying template files..."

# Copy GitHub Actions workflows
cp -r "$SCRIPT_DIR/.github/workflows/"* .github/workflows/ 2>/dev/null || true

# Copy Fastlane files
cp "$SCRIPT_DIR/fastlane/Fastfile" fastlane/ 2>/dev/null || true
cp "$SCRIPT_DIR/fastlane/Appfile" fastlane/ 2>/dev/null || true

# Copy scripts
cp "$SCRIPT_DIR/scripts/"*.sh scripts/ 2>/dev/null || true
chmod +x scripts/*.sh

# Copy config templates
cp -r "$SCRIPT_DIR/.cicd/"* .cicd/ 2>/dev/null || true

echo "✅ Template files copied"

echo ""
echo "🔧 Configuring for your project..."

# Create project config
cat > .cicd/config.yml << EOF
# Android CI/CD Configuration
# Generated on $(date)

app:
  name: $APP_NAME
  package: $PACKAGE_NAME
  
build:
  module: $APP_MODULE
  flavors:
    - production
    - staging
    - dev
  gradle_version: 8.1.0
  kotlin_version: 1.9.0
  compile_sdk: 34
  min_sdk: 21
  target_sdk: 34
  
signing:
  keystore_path: ../signing/release.keystore
  
test:
  unit_test_command: "./gradlew test"
  instrumented_test_command: "./gradlew connectedAndroidTest"
  lint_command: "./gradlew lint"
  
deploy:
  beta_track: beta
  production_track: production
  initial_rollout_percentage: 10
  
notifications:
  slack_webhook: \${SLACK_WEBHOOK}
  email_enabled: false
EOF

echo "✅ Configuration created"

# Update Fastlane Appfile
cat > fastlane/Appfile << EOF
# Fastlane Appfile
# Generated for $APP_NAME

json_key_file(ENV["PLAY_STORE_JSON_KEY_PATH"])
package_name("$PACKAGE_NAME")
EOF

echo "✅ Fastlane configured"

# Create version management config
cat > scripts/version-config.sh << EOF
#!/bin/bash
# Version configuration for $APP_NAME

# Module to update version in
MODULE_NAME="$APP_MODULE"

# Build file path
BUILD_FILE="\$MODULE_NAME/build.gradle"
if [ ! -f "\$BUILD_FILE" ]; then
    BUILD_FILE="\$MODULE_NAME/build.gradle.kts"
fi

# Flavors to update (space-separated)
FLAVORS="production staging dev"

# Version name pattern
VERSION_PATTERN="versionName"
VERSION_CODE_PATTERN="versionCode"
EOF

chmod +x scripts/version-config.sh

echo "✅ Version management configured"

# Create .gitignore entries
if ! grep -q "# CI/CD" .gitignore 2>/dev/null; then
    cat >> .gitignore << EOF

# CI/CD
*.keystore
*.jks
local.properties
play-store-key.json
signing/
fastlane/report.xml
fastlane/Preview.html
fastlane/screenshots
fastlane/test_output
*.aab
*.apk
EOF
    echo "✅ Updated .gitignore"
fi

# Create sample local.properties
cat > local.properties.example << EOF
# Example local.properties for CI/CD
# Copy this to local.properties and fill in your values

# Signing
RELEASE_STORE_PASSWORD=your_keystore_password
RELEASE_KEY_ALIAS=your_key_alias
RELEASE_KEY_PASSWORD=your_key_password

# Play Store
PLAY_STORE_JSON_KEY_PATH=/path/to/play-store-key.json

# Optional
SLACK_WEBHOOK=https://hooks.slack.com/services/YOUR/WEBHOOK/URL
EOF

echo "✅ Created local.properties.example"

# Create initial CHANGELOG
if [ ! -f "CHANGELOG.md" ]; then
    cat > CHANGELOG.md << EOF
# Changelog

All notable changes to $APP_NAME will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Android CI/CD pipeline

EOF
    echo "✅ Created CHANGELOG.md"
fi

echo ""
echo "📋 Setup Checklist"
echo "=================="
echo ""
echo "✅ Complete:"
echo "  • Directory structure created"
echo "  • Template files copied"
echo "  • Configuration generated"
echo "  • Scripts made executable"
echo ""
echo "⏳ Required Actions:"
echo ""
echo "1. Generate signing keystore:"
echo "   keytool -genkey -v -keystore signing/release.keystore \\"
echo "     -alias $APP_NAME-release -keyalg RSA -keysize 2048 -validity 10000"
echo ""
echo "2. Set up Play Store:"
echo "   • Create service account in Google Play Console"
echo "   • Download JSON key"
echo "   • Grant necessary permissions"
echo ""
echo "3. Add GitHub Secrets:"
echo "   • ENCODED_KEYSTORE (base64 -i signing/release.keystore)"
echo "   • RELEASE_STORE_PASSWORD"
echo "   • RELEASE_KEY_ALIAS"
echo "   • RELEASE_KEY_PASSWORD"
echo "   • PLAY_STORE_JSON_KEY (base64 -i play-store-key.json)"
echo ""
echo "4. Create local.properties from example:"
echo "   cp local.properties.example local.properties"
echo "   # Then edit with your values"
echo ""
echo "5. Commit the CI/CD setup:"
echo "   git add ."
echo "   git commit -m \"ci: add automated deployment pipeline\""
echo ""
echo "📚 Documentation"
echo "==============="
echo ""
echo "• Quick start: ./scripts/deploy-beta.sh"
echo "• Bump version: ./scripts/bump-version.sh [major|minor|patch]"
echo "• Generate notes: ./scripts/generate-release-notes.sh"
echo "• Full docs: https://github.com/your-org/android-cicd-template"
echo ""
echo "✅ Setup complete! Happy deploying! 🚀"