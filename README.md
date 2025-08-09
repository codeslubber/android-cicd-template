# 🚀 Android CI/CD Template

A complete, production-ready CI/CD pipeline for Android apps with automated Play Store deployment.

## ✨ Features

- 🎯 **One-command setup** - Get running in minutes
- 📱 **Play Store deployment** - Beta and production tracks
- 🔄 **GitHub Actions CI/CD** - Fully automated pipeline
- 📊 **Version management** - Automatic bumping and tagging
- 📝 **Release notes** - Generated from commit history
- 🔐 **Secure** - Proper secrets management
- 🎭 **Multi-flavor support** - Dev, staging, production
- 📈 **Staged rollouts** - Gradual production releases

## 🏃 Quick Start

### 1. Add to Your Project

```bash
# Clone the template
git clone https://github.com/your-org/android-cicd-template.git temp-cicd

# Run setup script
./temp-cicd/setup.sh

# Remove temp directory
rm -rf temp-cicd
```

### 2. Configure

Edit `.cicd/config.yml`:
```yaml
app:
  name: YourApp
  package: com.example.app
  
build:
  module: app  # or your module name
  flavors:
    - production
    - staging
    - dev
```

### 3. Add Secrets

Add to GitHub repository secrets:
- `ENCODED_KEYSTORE`
- `RELEASE_STORE_PASSWORD`
- `RELEASE_KEY_ALIAS`
- `RELEASE_KEY_PASSWORD`
- `PLAY_STORE_JSON_KEY`

### 4. Deploy!

```bash
# Deploy beta
git push origin beta

# Or manually
./scripts/deploy-beta.sh
```

## 📁 What Gets Added

```
your-project/
├── .github/
│   └── workflows/
│       ├── ci.yml              # Continuous integration
│       ├── deploy-beta.yml     # Beta deployment
│       └── promote-prod.yml    # Production promotion
├── .cicd/
│   ├── config.yml              # Project configuration
│   └── templates/              # Template files
├── fastlane/
│   ├── Fastfile               # Fastlane configuration
│   ├── Appfile                # App configuration
│   └── metadata/              # Play Store metadata
└── scripts/
    ├── setup.sh               # Initial setup
    ├── deploy-beta.sh         # Deploy beta
    ├── deploy-prod.sh         # Deploy production
    ├── bump-version.sh        # Version management
    └── generate-notes.sh      # Release notes
```

## 🛠️ Setup Guide

### Prerequisites

1. **Play Store Console Access**
2. **Service Account with JSON key**
3. **Release keystore**
4. **Ruby & Fastlane installed**

### Detailed Setup

1. **Run Setup Script**
   ```bash
   ./setup.sh
   ```
   This will:
   - Copy all necessary files
   - Configure for your project
   - Create required directories
   - Set up git hooks

2. **Configure Play Store**
   - Create service account
   - Download JSON key
   - Grant permissions in Play Console

3. **Add GitHub Secrets**
   ```bash
   # Encode keystore
   base64 -i release.keystore | pbcopy
   # Add as ENCODED_KEYSTORE secret
   ```

4. **Customize Workflows** (optional)
   - Edit `.github/workflows/*.yml`
   - Adjust test commands
   - Add custom steps

## 🔄 Workflows

### CI Pipeline
- Triggers: All PRs and pushes
- Actions: Lint, test, build
- Outputs: Test reports, APK artifacts

### Beta Deployment
- Triggers: Push to `beta` branch
- Actions: Test, build, deploy to Play Store beta
- Outputs: AAB, mapping files, release notes

### Production Promotion
- Triggers: Manual workflow dispatch
- Actions: Promote beta to production
- Features: Staged rollout, safety checks

## 📝 Version Management

### Bump Version
```bash
./scripts/bump-version.sh patch  # 1.0.0 -> 1.0.1
./scripts/bump-version.sh minor  # 1.0.0 -> 1.1.0
./scripts/bump-version.sh major  # 1.0.0 -> 2.0.0
```

### Generate Release Notes
```bash
./scripts/generate-notes.sh
# Generates from git history
# Uses conventional commits
# Respects Play Store limits
```

## 🎯 Best Practices

### Branch Strategy
```
main ─────────────────► Production
  └── beta ───────────► Beta track
       └── develop ───► Development
            └── feature/* → Features
```

### Commit Convention
```bash
feat: Add user authentication
fix: Resolve crash on Android 13
perf: Optimize image loading
docs: Update README
chore: Update dependencies
```

### Release Process
1. Merge to `beta` branch
2. Automatic deployment to beta
3. Test for 3-7 days
4. Promote to production (staged)
5. Monitor metrics

## 🔧 Customization

### Config Options

```yaml
# .cicd/config.yml
app:
  name: YourApp
  package: com.example.app
  
build:
  module: app
  flavors:
    - production
    - staging
  test_command: "./gradlew test"
  lint_command: "./gradlew lint"
  
deploy:
  track: beta
  rollout_percentage: 10
  auto_promote: false
  
notifications:
  slack_webhook: ${SLACK_WEBHOOK}
  email: team@example.com
```

### Custom Scripts

Add to `scripts/hooks/`:
- `pre-deploy.sh` - Run before deployment
- `post-deploy.sh` - Run after deployment
- `test-additions.sh` - Extra tests

## 🐛 Troubleshooting

### Common Issues

**"Version code exists"**
```bash
./scripts/bump-version.sh patch
```

**"Signing key not found"**
- Check ENCODED_KEYSTORE secret
- Verify keystore password

**"API access denied"**
- Check service account permissions
- Verify JSON key is valid

### Debug Commands

```bash
# Test locally without upload
fastlane android beta skip_upload:true

# Validate signing
jarsigner -verify build/outputs/bundle/release/*.aab

# Check workflow syntax
act -l  # Using https://github.com/nektos/act
```

## 📊 Monitoring

### Metrics to Track
- Crash rate < 1%
- ANR rate < 0.47%
- User ratings
- Install/uninstall rates

### Tools
- Play Console Statistics
- Firebase Crashlytics
- GitHub Actions insights

## 🤝 Contributing

1. Fork the template repository
2. Create feature branch
3. Make improvements
4. Submit pull request

## 📜 License

MIT License - Use freely in your projects

## 🆘 Support

- [Documentation](https://github.com/your-org/android-cicd-template/wiki)
- [Issues](https://github.com/your-org/android-cicd-template/issues)
- [Discussions](https://github.com/your-org/android-cicd-template/discussions)

---

Made with ❤️ for Android developers

**Ready to automate your deployments? [Use this template](https://github.com/your-org/android-cicd-template/generate)**