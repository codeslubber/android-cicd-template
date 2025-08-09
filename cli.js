#!/usr/bin/env node

const { program } = require('commander');
const chalk = require('chalk');
const inquirer = require('inquirer');
const ora = require('ora');
const fs = require('fs-extra');
const path = require('path');
const { execSync } = require('child_process');
const yaml = require('js-yaml');

const TEMPLATE_DIR = path.join(__dirname, 'template');

program
  .name('android-cicd')
  .description('Android CI/CD pipeline setup tool')
  .version('1.0.0');

program
  .command('init')
  .description('Initialize CI/CD in your Android project')
  .action(async () => {
    console.log(chalk.blue.bold('\n🚀 Android CI/CD Setup\n'));
    
    // Check if in Android project
    if (!fs.existsSync('settings.gradle') && !fs.existsSync('settings.gradle.kts')) {
      console.log(chalk.red('❌ This doesn\'t appear to be an Android project root.'));
      process.exit(1);
    }
    
    // Gather project info
    const answers = await inquirer.prompt([
      {
        type: 'input',
        name: 'appName',
        message: 'What is your app name?',
        validate: input => input.length > 0
      },
      {
        type: 'input',
        name: 'packageName',
        message: 'What is your package name?',
        default: detectPackageName(),
        validate: input => /^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$/.test(input)
      },
      {
        type: 'input',
        name: 'moduleName',
        message: 'What is your app module name?',
        default: detectModuleName()
      },
      {
        type: 'checkbox',
        name: 'flavors',
        message: 'Select build flavors to configure:',
        choices: ['production', 'staging', 'dev', 'qa'],
        default: ['production', 'staging', 'dev']
      },
      {
        type: 'confirm',
        name: 'useGitHubActions',
        message: 'Set up GitHub Actions workflows?',
        default: true
      },
      {
        type: 'confirm',
        name: 'useFastlane',
        message: 'Set up Fastlane?',
        default: true
      }
    ]);
    
    const spinner = ora('Setting up CI/CD pipeline...').start();
    
    try {
      // Create directories
      const dirs = [
        '.cicd',
        'scripts',
        'signing'
      ];
      
      if (answers.useGitHubActions) {
        dirs.push('.github/workflows');
      }
      
      if (answers.useFastlane) {
        dirs.push('fastlane', 'fastlane/metadata/android/en-US/changelogs');
      }
      
      dirs.forEach(dir => fs.ensureDirSync(dir));
      
      // Copy template files
      await copyTemplates(answers);
      
      // Generate config
      await generateConfig(answers);
      
      // Update .gitignore
      await updateGitignore();
      
      spinner.succeed('CI/CD pipeline set up successfully!');
      
      // Show next steps
      console.log(chalk.green('\n✅ Setup complete!\n'));
      console.log(chalk.yellow('Next steps:'));
      console.log('1. Generate signing keystore:');
      console.log(chalk.gray(`   keytool -genkey -v -keystore signing/release.keystore \\
     -alias ${answers.appName}-release -keyalg RSA -keysize 2048 -validity 10000`));
      console.log('\n2. Set up Play Store service account');
      console.log('\n3. Add GitHub secrets (see README.md)');
      console.log('\n4. Run: ' + chalk.cyan('android-cicd deploy beta'));
      
    } catch (error) {
      spinner.fail('Setup failed');
      console.error(chalk.red(error.message));
      process.exit(1);
    }
  });

program
  .command('deploy <track>')
  .description('Deploy to Play Store (beta/production)')
  .option('-s, --skip-tests', 'Skip running tests')
  .action(async (track, options) => {
    const validTracks = ['beta', 'production', 'alpha', 'internal'];
    if (!validTracks.includes(track)) {
      console.log(chalk.red(`Invalid track. Choose from: ${validTracks.join(', ')}`));
      process.exit(1);
    }
    
    const spinner = ora(`Deploying to ${track}...`).start();
    
    try {
      // Run tests unless skipped
      if (!options.skipTests) {
        spinner.text = 'Running tests...';
        execSync('./gradlew test', { stdio: 'pipe' });
      }
      
      // Build
      spinner.text = 'Building release...';
      execSync('./gradlew bundleRelease', { stdio: 'pipe' });
      
      // Deploy with Fastlane
      spinner.text = `Uploading to ${track}...`;
      execSync(`fastlane android ${track}`, { stdio: 'pipe' });
      
      spinner.succeed(`Deployed to ${track} successfully!`);
      
    } catch (error) {
      spinner.fail('Deployment failed');
      console.error(chalk.red(error.message));
      process.exit(1);
    }
  });

program
  .command('bump <type>')
  .description('Bump version (major/minor/patch)')
  .action(async (type) => {
    if (!['major', 'minor', 'patch'].includes(type)) {
      console.log(chalk.red('Invalid type. Use: major, minor, or patch'));
      process.exit(1);
    }
    
    try {
      execSync(`./scripts/bump-version.sh ${type}`, { stdio: 'inherit' });
    } catch (error) {
      console.error(chalk.red('Version bump failed'));
      process.exit(1);
    }
  });

program
  .command('release-notes')
  .description('Generate release notes from git history')
  .action(async () => {
    try {
      execSync('./scripts/generate-release-notes.sh', { stdio: 'inherit' });
    } catch (error) {
      console.error(chalk.red('Failed to generate release notes'));
      process.exit(1);
    }
  });

program
  .command('status')
  .description('Check CI/CD configuration status')
  .action(async () => {
    console.log(chalk.blue.bold('\n📊 CI/CD Status\n'));
    
    const checks = [
      { name: 'GitHub Actions', exists: fs.existsSync('.github/workflows') },
      { name: 'Fastlane', exists: fs.existsSync('fastlane/Fastfile') },
      { name: 'Scripts', exists: fs.existsSync('scripts/deploy-beta.sh') },
      { name: 'Signing keystore', exists: fs.existsSync('signing/release.keystore') },
      { name: 'Play Store key', exists: fs.existsSync('play-store-key.json') },
      { name: 'Config file', exists: fs.existsSync('.cicd/config.yml') }
    ];
    
    checks.forEach(check => {
      const status = check.exists ? chalk.green('✓') : chalk.red('✗');
      console.log(`${status} ${check.name}`);
    });
    
    // Check for secrets in env
    console.log(chalk.blue.bold('\n🔐 Environment Variables\n'));
    const envVars = [
      'RELEASE_STORE_PASSWORD',
      'RELEASE_KEY_ALIAS',
      'RELEASE_KEY_PASSWORD',
      'PLAY_STORE_JSON_KEY_PATH'
    ];
    
    envVars.forEach(envVar => {
      const status = process.env[envVar] ? chalk.green('✓') : chalk.yellow('⚠');
      console.log(`${status} ${envVar}`);
    });
  });

// Helper functions
function detectPackageName() {
  try {
    const manifest = fs.readFileSync('app/src/main/AndroidManifest.xml', 'utf-8');
    const match = manifest.match(/package="([^"]+)"/);
    return match ? match[1] : '';
  } catch {
    return '';
  }
}

function detectModuleName() {
  if (fs.existsSync('app')) return 'app';
  if (fs.existsSync('mobile')) return 'mobile';
  return 'app';
}

async function copyTemplates(config) {
  const templatePath = path.join(__dirname, 'template');
  
  if (config.useGitHubActions) {
    await fs.copy(
      path.join(templatePath, '.github'),
      '.github',
      { overwrite: false }
    );
  }
  
  if (config.useFastlane) {
    await fs.copy(
      path.join(templatePath, 'fastlane'),
      'fastlane',
      { overwrite: false }
    );
  }
  
  await fs.copy(
    path.join(templatePath, 'scripts'),
    'scripts',
    { overwrite: false }
  );
  
  // Make scripts executable
  const scripts = await fs.readdir('scripts');
  scripts.forEach(script => {
    if (script.endsWith('.sh')) {
      fs.chmodSync(path.join('scripts', script), '755');
    }
  });
}

async function generateConfig(answers) {
  const config = {
    app: {
      name: answers.appName,
      package: answers.packageName
    },
    build: {
      module: answers.moduleName,
      flavors: answers.flavors
    },
    deploy: {
      beta_track: 'beta',
      production_track: 'production'
    }
  };
  
  await fs.writeFile(
    '.cicd/config.yml',
    yaml.dump(config),
    'utf-8'
  );
}

async function updateGitignore() {
  const gitignoreEntries = `
# CI/CD
*.keystore
*.jks
local.properties
play-store-key.json
signing/
fastlane/report.xml
fastlane/Preview.html
fastlane/screenshots
*.aab
*.apk
`;

  if (fs.existsSync('.gitignore')) {
    const current = await fs.readFile('.gitignore', 'utf-8');
    if (!current.includes('# CI/CD')) {
      await fs.appendFile('.gitignore', gitignoreEntries);
    }
  } else {
    await fs.writeFile('.gitignore', gitignoreEntries);
  }
}

program.parse(process.argv);